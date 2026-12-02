<#
.SYNOPSIS
    Creates one resource group per engineer (MTSLab-mts01 ... MTSLab-mts08) and gives
    each engineer the roles the hybrid labs need on their own group only.

.DESCRIPTION
    Run it once, as the instructor, from any machine with the Az PowerShell module
    (Install-Module Az -Scope CurrentUser), signed in with an account that can create
    resource groups and assign roles in the subscription (Owner, or Contributor + User
    Access Administrator).

    For each engineer:
      - resource group MTSLab-mtsNN in France Central
      - Contributor                 (Labs 2, 3, 5, 6, 8: Arc machine, updates, workspace, DCR)
      - Resource Policy Contributor (Lab 4: assign the security baseline policy)

    Map each lab user to their Entra ID sign-in name with -Users. Guest accounts (other
    companies) must be invited to the tenant first. Engineers with no account
    in the map are skipped for the role assignments (the group is still created).
    Safe to run again: existing groups and role assignments are kept.

.EXAMPLE
    .\New-MtsResourceGroups.ps1 -SubscriptionId 7288b6d1-... -Users @{
        mts01 = 'amina@ebigpictures.com'
        mts02 = 'youssef@partner.com'
    }
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory)] [string] $SubscriptionId,
    [hashtable] $Users = @{},
    [int]    $Count    = 8,
    [string] $Prefix   = 'MTSLab',
    [string] $Location = 'francecentral',
    [string[]] $Roles  = @('Contributor', 'Resource Policy Contributor')
)

$ErrorActionPreference = 'Stop'
if (-not (Get-AzContext)) { Connect-AzAccount | Out-Null }
Set-AzContext -Subscription $SubscriptionId | Out-Null

# Resource providers the labs use (registering twice is harmless)
foreach ($rp in 'Microsoft.HybridCompute', 'Microsoft.GuestConfiguration', 'Microsoft.HybridConnectivity',
                'Microsoft.AzureArcData', 'Microsoft.Compute', 'Microsoft.OperationalInsights', 'Microsoft.Insights') {
    if ((Get-AzResourceProvider -ProviderNamespace $rp).RegistrationState -contains 'NotRegistered') {
        if ($PSCmdlet.ShouldProcess($rp, 'Register resource provider')) { Register-AzResourceProvider -ProviderNamespace $rp | Out-Null }
    }
}

foreach ($n in 1..$Count) {
    $user = 'mts{0:D2}' -f $n
    $rg   = "$Prefix-$user"

    if (-not (Get-AzResourceGroup -Name $rg -ErrorAction SilentlyContinue)) {
        if ($PSCmdlet.ShouldProcess($rg, "Create resource group in $Location")) {
            New-AzResourceGroup -Name $rg -Location $Location -Tag @{ Purpose = 'mts-hybrid-lab'; Engineer = $user } | Out-Null
            Write-Host "$rg created" -ForegroundColor Green
        }
    } else { Write-Host "$rg already exists" }

    $upn = $Users[$user]
    if (-not $upn) { Write-Host "  no account given for $user, roles skipped" -ForegroundColor Yellow; continue }
    $scope = (Get-AzResourceGroup -Name $rg).ResourceId
    foreach ($role in $Roles) {
        if (Get-AzRoleAssignment -SignInName $upn -RoleDefinitionName $role -Scope $scope -ErrorAction SilentlyContinue) {
            Write-Host "  $upn already $role"
        } elseif ($PSCmdlet.ShouldProcess("$upn on $rg", "Assign $role")) {
            New-AzRoleAssignment -SignInName $upn -RoleDefinitionName $role -Scope $scope | Out-Null
            Write-Host "  $upn : $role" -ForegroundColor Green
        }
    }
}
Write-Host "`nEach engineer picks MTSLab-mtsNN in Azure Arc Setup (Lab 2) and assigns the Lab 4 policy to it."
