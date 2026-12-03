<#
.SYNOPSIS
    Sets up the hybrid labs for the MTS team: one resource group per engineer, the roles
    the labs need on that group only, guardrails, and a budget.

.DESCRIPTION
    Run it once, as the instructor, from any machine with the Az PowerShell module
    (Install-Module Az -Scope CurrentUser), signed in with an account that is Owner of the
    subscription (or Contributor + User Access Administrator).

    Subscription (once):
      - registers the resource providers the labs use

    For each engineer, on resource group MTSLab-mtsNN (France Central) only:
      Roles
      - Contributor                          Labs 2, 3, 5, 6: Arc machine, updates, monitoring
      - Resource Policy Contributor          Lab 4: assign the security baseline policy
      - Role Based Access Control Administrator, WITH A CONDITION: the engineer can assign
        or remove only these roles, nothing else:
          * Guest Configuration Resource Contributor   (Lab 4: the policy's managed identity)
          * Windows Admin Center Administrator Login   (Lab 8: sign in to WAC in Azure)
        Contributor alone can't give access to anyone, so engineers can't widen their rights.
      Guardrails (Azure Policy, Deny)
      - Allowed locations: France Central (+ "global", for action groups and alert rules)
      - Not allowed resource types: Azure VMs and scale sets, AKS, App Service, SQL and
        other databases, storage accounts, public IPs and gateways, AI and ML services...
        A deny list blocks the costly things without breaking a lab that creates a type
        we didn't foresee (an allow list would).
      Budget
      - monthly budget on the group (default 20, in the subscription's billing currency),
        email to -BudgetEmail at 80%

    Map each lab user to their Entra ID account with -Users (user principal name, or the
    email address of a guest). Guests from other companies must be invited to the tenant
    first. Engineers with no account in the map get the group, guardrails and budget, but
    no roles. Safe to run again: what already exists is kept.

    Still for you, the instructor: Defender for Servers (Lab 7, subscription level).

.EXAMPLE
    .\New-MtsResourceGroups.ps1 -SubscriptionId <subscription id> -BudgetEmail you@company.com -Users @{
        mts01 = 'amina@ebigpictures.com'
        mts02 = 'youssef@partner.com'
    }

.EXAMPLE
    # See what would be done, change nothing
    .\New-MtsResourceGroups.ps1 -SubscriptionId <subscription id> -BudgetEmail you@company.com -WhatIf
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory)] [string] $SubscriptionId,
    [Parameter(Mandatory)] [string] $BudgetEmail,
    [hashtable] $Users       = @{},
    [int]      $Count        = 8,
    [string]   $Prefix       = 'MTSLab',
    [string]   $Location     = 'francecentral',
    [int]      $BudgetAmount = 20,
    [string[]] $NotAllowedTypes = @(
        'Microsoft.Compute/virtualMachines', 'Microsoft.Compute/virtualMachineScaleSets',
        'Microsoft.Compute/disks', 'Microsoft.Compute/snapshots',
        'Microsoft.ContainerService/managedClusters', 'Microsoft.ContainerInstance/containerGroups',
        'Microsoft.Web/sites', 'Microsoft.Web/serverFarms',
        'Microsoft.Sql/servers', 'Microsoft.Sql/managedInstances',
        'Microsoft.DBforPostgreSQL/flexibleServers', 'Microsoft.DBforMySQL/flexibleServers',
        'Microsoft.DocumentDB/databaseAccounts', 'Microsoft.Cache/redis',
        'Microsoft.Storage/storageAccounts',
        'Microsoft.Network/publicIPAddresses', 'Microsoft.Network/virtualNetworkGateways',
        'Microsoft.Network/azureFirewalls', 'Microsoft.Network/applicationGateways',
        'Microsoft.Network/bastionHosts', 'Microsoft.Network/natGateways',
        'Microsoft.CognitiveServices/accounts', 'Microsoft.MachineLearningServices/workspaces',
        'Microsoft.Databricks/workspaces', 'Microsoft.Synapse/workspaces',
        'Microsoft.HDInsight/clusters', 'Microsoft.AVS/privateClouds')
)

$ErrorActionPreference = 'Stop'
if (-not (Get-AzContext)) { Connect-AzAccount | Out-Null }
Set-AzContext -Subscription $SubscriptionId | Out-Null

# --- Subscription: resource providers -------------------------------------
foreach ($rp in 'Microsoft.HybridCompute', 'Microsoft.GuestConfiguration', 'Microsoft.HybridConnectivity',
                'Microsoft.AzureArcData', 'Microsoft.Compute', 'Microsoft.Maintenance',
                'Microsoft.OperationalInsights', 'Microsoft.Insights', 'Microsoft.Monitor',
                'Microsoft.AlertsManagement', 'Microsoft.Dashboard', 'Microsoft.PolicyInsights') {
    if ((Get-AzResourceProvider -ProviderNamespace $rp).RegistrationState -contains 'NotRegistered') {
        if ($PSCmdlet.ShouldProcess($rp, 'Register resource provider')) { Register-AzResourceProvider -ProviderNamespace $rp | Out-Null }
    }
}

# --- What the engineers may delegate (looked up, not hard-coded) ------------
$delegable = @(
    (Get-AzRoleDefinition -Name 'Guest Configuration Resource Contributor').Id,
    (Get-AzRoleDefinition -Name 'Windows Admin Center Administrator Login').Id
) -join ', '
$condition = "((!(ActionMatches{'Microsoft.Authorization/roleAssignments/write'})) OR " +
             "(@Request[Microsoft.Authorization/roleAssignments:RoleDefinitionId] ForAnyOfAnyValues:GuidEquals {$delegable})) AND " +
             "((!(ActionMatches{'Microsoft.Authorization/roleAssignments/delete'})) OR " +
             "(@Resource[Microsoft.Authorization/roleAssignments:RoleDefinitionId] ForAnyOfAnyValues:GuidEquals {$delegable}))"

$polLocations = Get-AzPolicyDefinition -Id '/providers/Microsoft.Authorization/policyDefinitions/e56962a6-4747-49cd-b67b-bf8b01975c4c'  # Allowed locations
$polNotTypes  = Get-AzPolicyDefinition -Id '/providers/Microsoft.Authorization/policyDefinitions/6c112d4e-5bc7-47ae-a041-ea2d9dccd749'  # Not allowed resource types
$monthStart   = Get-Date -Day 1 -Hour 0 -Minute 0 -Second 0 -Millisecond 0

function Find-ObjectId([string] $Account) {
    $u = Get-AzADUser -UserPrincipalName $Account -ErrorAction SilentlyContinue
    if (-not $u) { $u = Get-AzADUser -Filter "mail eq '$Account'" -ErrorAction SilentlyContinue | Select-Object -First 1 }
    if ($u) { $u.Id }
}

function Grant-Role([string] $ObjectId, [string] $Role, [string] $Scope, [string] $Who, [string] $Cond) {
    $existing = Get-AzRoleAssignment -ObjectId $ObjectId -RoleDefinitionName $Role -Scope $Scope -ErrorAction SilentlyContinue |
                Where-Object Scope -eq $Scope
    if ($existing) { Write-Host "  $Who already $Role"; return }
    if (-not $PSCmdlet.ShouldProcess("$Who on $Scope", "Assign $Role")) { return }
    $p = @{ ObjectId = $ObjectId; RoleDefinitionName = $Role; Scope = $Scope }
    if ($Cond) { $p.Condition = $Cond; $p.ConditionVersion = '2.0'; $p.Description = 'Hybrid labs: may assign only the Guest Configuration Resource Contributor and WAC Administrator Login roles' }
    New-AzRoleAssignment @p | Out-Null
    Write-Host "  $Who : $Role$(if ($Cond) { ' (with condition)' })" -ForegroundColor Green
}

foreach ($n in 1..$Count) {
    $user = 'mts{0:D2}' -f $n
    $rg   = "$Prefix-$user"
    Write-Host "`n$rg" -ForegroundColor Cyan

    # Resource group
    if (-not (Get-AzResourceGroup -Name $rg -ErrorAction SilentlyContinue)) {
        if ($PSCmdlet.ShouldProcess($rg, "Create resource group in $Location")) {
            New-AzResourceGroup -Name $rg -Location $Location -Tag @{ Purpose = 'mts-hybrid-lab'; Engineer = $user } | Out-Null
            Write-Host "  created" -ForegroundColor Green
        }
    }
    $scope = "/subscriptions/$SubscriptionId/resourceGroups/$rg"

    # Guardrails
    $guards = @(
        @{ Name = "$user-allowed-locations"; Def = $polLocations; Display = "Labs $user - allowed locations";
           Params = @{ listOfAllowedLocations = @($Location, 'global') } },
        @{ Name = "$user-not-allowed-types"; Def = $polNotTypes; Display = "Labs $user - not allowed resource types";
           Params = @{ listOfResourceTypesNotAllowed = $NotAllowedTypes; effect = 'Deny' } })
    foreach ($g in $guards) {
        if (Get-AzPolicyAssignment -Name $g.Name -Scope $scope -ErrorAction SilentlyContinue) { Write-Host "  policy $($g.Name) already assigned"; continue }
        if ($PSCmdlet.ShouldProcess($rg, "Assign policy $($g.Display)")) {
            New-AzPolicyAssignment -Name $g.Name -DisplayName $g.Display -Scope $scope -PolicyDefinition $g.Def -PolicyParameterObject $g.Params | Out-Null
            Write-Host "  policy: $($g.Display)" -ForegroundColor Green
        }
    }

    # Budget
    $budget = "budget-$user"
    if (Get-AzConsumptionBudget -ResourceGroupName $rg -Name $budget -ErrorAction SilentlyContinue) { Write-Host "  $budget already exists" }
    elseif ($PSCmdlet.ShouldProcess($rg, "Create monthly budget $BudgetAmount")) {
        try {
            New-AzConsumptionBudget -ResourceGroupName $rg -Name $budget -Amount $BudgetAmount -Category Cost `
                -TimeGrain Monthly -StartDate $monthStart -ContactEmail $BudgetEmail `
                -NotificationKey 'at80percent' -NotificationThreshold 80 -NotificationEnabled | Out-Null
            Write-Host "  budget: $BudgetAmount a month, mail at 80%" -ForegroundColor Green
        } catch {
            Write-Host "  budget not created ($($_.Exception.Message)). Create it in Cost Management > Budgets." -ForegroundColor Yellow
        }
    }

    # Roles
    $account = $Users[$user]
    if (-not $account) { Write-Host "  no account given for $user, roles skipped" -ForegroundColor Yellow; continue }
    $oid = Find-ObjectId $account
    if (-not $oid) { Write-Host "  $account not found in the tenant (invite guests first), roles skipped" -ForegroundColor Yellow; continue }
    Grant-Role $oid 'Contributor'                 $scope $account
    Grant-Role $oid 'Resource Policy Contributor' $scope $account
    Grant-Role $oid 'Role Based Access Control Administrator' $scope $account $condition
}

Write-Host "`nDone. Each engineer works only in their own $Prefix-mtsNN resource group."
Write-Host "Test the access with one engineer account before the group starts (Labs 2, 4 and 5)."
