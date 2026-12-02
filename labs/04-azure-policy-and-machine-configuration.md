# Lab 4: Azure Policy and Machine Configuration (30 min + 30 to 60 min wait)

[← Lab 3](03-hotpatching-with-azure-arc.md) · [Overview](../README.md) · [Lab 5 →](05-azure-monitor.md)

In this lab you audit your server against Microsoft's security baseline, from Azure, with one policy assignment. That's how a customer proves compliance across hundreds of servers. Your server isn't hardened yet: you do that in Lab 9 and watch this compliance go up.

**What's the difference?** **Azure Policy** sets rules on Azure resources. **Machine Configuration** (formerly Guest Configuration) carries those rules **inside the operating system**, through the Arc agent. Think of it as Group Policy that works for any server, domain-joined or not, on-premises or in another cloud, with one compliance dashboard.

**Audit or fix?** The policy you use here only **audits** (effect **AuditIfNotExists**): it reads the server's settings and reports. It changes nothing.

### Part A — Find the policies for your server

1. In the portal, open your machine: **Azure Arc** > **Machines** > **WS25-VMnn**.
2. Open **Operations** > **Policies**. No assignment yet: "No assignments to display within the given scope".

   ![The Policies page of the server, with no assignment yet](../images/lab04/01-policies-empty.png)

3. Optional, to see what Azure recommends: on **Overview** > **Capabilities**, select the **Policies** card. **Assign recommended policies** lists five Machine Configuration policies, starting with the security baseline you're about to assign. Note the banner: these assignments are **billed monthly** on Arc servers. Close the pane without assigning anything.

   ![Assign recommended policies, with the billing note](../images/lab04/02-recommended-policies.png)

   > **Talking point:** that monthly charge disappears with **Azure benefits** (Lab 2, Part D). Machine Configuration is one of the services included for servers with Software Assurance or pay-as-you-go.

### Part B — Assign the security baseline

4. Back on **Policies**, select **Assign policy**.
5. On **Basics**, next to **Policy definition**, select **…**. Search for **Windows machines should meet requirements of the Azure compute security baseline**, tick it and select **Add**. For Windows Server 2025, this baseline is powered by the same **OSConfig** engine you'll use in Lab 9.

   ![Selecting the Azure compute security baseline definition](../images/lab04/03-definition.png)

6. Still on **Basics**:
   - **Scope:** already your server, `MTSLab-mtsNN/WS25-VMnn`, because you started from the machine. Each engineer audits only their own server.
   - **Version:** keep `3.*.*`.
   - **Assignment name:** shorten it and add your user name, for example `Azure compute security baseline - mts03`, so you find yours in the compliance lists.
   - **Policy enforcement:** keep **Default**.

   ![Basics: scope, definition, version and assignment name](../images/lab04/04-basics.png)

   > The blue banner asks you to assign the **Machine Configuration prerequisite initiative**. Ignore it: that initiative installs the Machine Configuration extension on **Azure VMs**. On an **Arc-enabled server**, it's already built into the Arc agent.

7. Select **Next** to go to **Parameters**:
   - **Include Arc connected servers:** **true**. That's the setting that makes the policy apply to your server.
   - **Baseline Settings:** leave it **empty**. Empty means the standard baseline. A customer who wants to change some rules uploads their own settings here.
   - **Effect:** keep **AuditIfNotExists**.
   - **Remediation Location:** leave **None selected**. It's only used when the policy fixes servers.

   ![Parameters: Include Arc connected servers set to true](../images/lab04/05-parameters.png)

8. **Remediation:** don't tick **Create a remediation task**. An audit has nothing to fix.

   ![Remediation: no task](../images/lab04/06-remediation.png)

9. **Managed identity:** keep the defaults. **Create a Managed Identity** is ticked and greyed out: even in audit mode, the policy creates a small **guest configuration assignment** on the machine, and the identity needs the **Guest Configuration Resource Contributor** role to do it. The identity's location doesn't have to match your server's region.

   ![Managed identity with the Guest Configuration Resource Contributor role](../images/lab04/07-managed-identity.png)

10. **Review + create:** check the scope, the assignment name and **Include Arc connected servers: true**, then select **Create**.

    ![Review + create](../images/lab04/08-review.png)

11. You get **Role Assignments creation succeeded**: the managed identity has its role.

    ![Role assignments created](../images/lab04/09-roles-created.png)

### Part C — Read the compliance results

12. On **Policies**, select **Refresh**. Your assignment is listed, with **Compliance state: Not started**. The first evaluation takes about **30 minutes**. Start Lab 5 and come back.

    ![The new assignment, not evaluated yet](../images/lab04/10-not-started.png)

13. When you come back, select **Refresh**, then your assignment, then your server. Look at the **Compliance reason** column:
    - **NoComplianceReport:** the Arc agent hasn't sent its report yet. Azure counts the server as non-compliant until the report arrives. Wait another 15 to 30 minutes and refresh. It isn't a failure.
    - Once the report is in, select the server to see **each rule**, its expected value and its current value. Many fail: the server still has default settings. Note the failing rules, because Lab 9 fixes most of them.

14. Open **Operations** > **Machine Configuration**. You see the same baseline assignment from the server's point of view. When its status leaves **Pending**, the report has arrived.

> **If it's still NoComplianceReport after an hour,** check on the VM that the Machine Configuration services of the Arc agent are running:
>
> ```powershell
> Get-Service GCArcService, ExtensionService
> azcmagent show
> ```
>
> Both services should be **Running**, and the agent **Connected**.

### Check yourself

- Why does the policy need a managed identity, even though it only audits? (It creates a guest configuration assignment resource on the machine, and that needs the Guest Configuration Resource Contributor role.)
- What does **NoComplianceReport** mean? (The agent hasn't reported yet. Wait and refresh.)
- What's the scope difference with Group Policy? (Azure Policy targets management groups, subscriptions, resource groups or a single resource. GPO targets domains and OUs.)

### Customer talking points

- **One compliance dashboard** for servers in the datacenter, at the edge and in other clouds, including servers that aren't in a domain.
- **Audit first, fix later:** the same baseline can report today and remediate once the customer has checked the impact on their applications.
- Audit reports are ready for **auditors and regulators**, without collecting RSoP from each server.
- **Machine Configuration is billed monthly on Arc servers, unless Azure benefits are activated** (Lab 2, Part D) with Software Assurance or pay-as-you-go.
- Good opening question: "How do you prove to your auditors that all your servers follow your security policy?"

---

[← Lab 3](03-hotpatching-with-azure-arc.md) · [Overview](../README.md) · [Lab 5 →](05-azure-monitor.md)
