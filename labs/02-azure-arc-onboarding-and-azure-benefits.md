# Lab 2: Azure Arc onboarding and Azure benefits (60 min)

[← Lab 1](01-windows-admin-center.md) · [Overview](../README.md) · [Lab 3 →](03-hotpatching-with-azure-arc.md)

In this lab your on-premises VM shows up in the Azure portal, next to cloud VMs, and you turn on the Azure benefits that come with Software Assurance. That's the core of every hybrid conversation.

**What is Azure Arc?** Azure Arc projects a server that runs **outside Azure** into Azure as a resource. A small agent, the **Azure Connected Machine agent**, runs on the server and talks to Azure over HTTPS (port 443). Think of it as giving your server an Azure passport: it stays at home, but Azure now knows it, can tag it, apply policy to it and update it.

**How do you connect it?** Windows Server 2025 has a built-in wizard, **Azure Arc Setup**. It downloads the agent, signs you in to Azure and connects the server, with no script to copy. That's the method in this lab.

> **Before you start:** you need an Azure account and **your own resource group**. In our lab, the instructor gives you both: the resource group is **MTSLab-mtsNN** (for example `MTSLab-mts03`), in **France Central**. Your server, and everything you create in the next labs, goes there.

### Part A — Install the agent with Azure Arc Setup

1. On your VM, open the **Start** menu and select **Azure Arc Setup**. It's pinned by default on Windows Server 2025. Accept the **User Account Control** prompt.

   ![Azure Arc Setup pinned in the Start menu](../images/lab02/01-start-menu.png)

2. On **Get Started with Azure Arc**, read what Arc gives you, then select **Next**. Selecting Next accepts the licence terms of the agent.

   ![Get Started with Azure Arc](../images/lab02/02-get-started.png)

3. The wizard checks the system requirements, prerequisites, network connection and disk space, then downloads and installs the **Azure Connected Machine agent**. It takes 3 to 5 minutes. When all six lines are green, select **Configure**.

   ![All checks passed and the agent installed](../images/lab02/03-installing.png)

### Part B — Connect the server to Azure

4. The **Azure Arc Configuration** wizard opens and lists the steps: sign in, resource details, Software Assurance. Select **Next**.

   ![Configure Azure Arc, with the steps on the left](../images/lab02/04-configure.png)

5. **Sign in to Azure:** keep **Azure Global**, then select **Sign in to Azure**. A browser window opens.

   ![Sign in to Azure, with the Azure Global cloud selected](../images/lab02/05-sign-in.png)

   On a Server Core machine, or a server with no browser, use **Generate code** instead and sign in from another device at `https://microsoft.com/devicelogin`.

6. In the browser, pick your Azure account and enter your password. When you see **Authentication complete**, close the tab and go back to the wizard.

   ![Pick an account](../images/lab02/06-pick-account.png)

7. The wizard shows **You have successfully signed in to Azure as** your account. Select **Next**.

   ![Signed in to Azure](../images/lab02/07-signed-in.png)

8. **Resource details:** this is where the server will live in Azure.
   - **Azure Active Directory Tenant:** your tenant (ours is **MTS Team**).
   - **Subscription:** your lab subscription.
   - **Resource Group:** your own, **MTSLab-mtsNN**. The screenshot shows the instructor's group, **MTSLab**.
   - **Azure Region:** **France Central**. It supports Windows Admin Center in Azure, which you use in Lab 8.
   - **Network Connectivity:** **Public endpoint**. The server talks to Azure directly on port 443. Customers who route traffic through a proxy pick **Proxy Server**.

   ![Resource details: tenant, subscription, resource group, region and connectivity](../images/lab02/08-resource-details.png)

9. **Claim Software Assurance benefits:** tick **I attest that I have a license covered by Software Assurance**, then **Next**.

   ![The Software Assurance attestation](../images/lab02/09-software-assurance.png)

   > **This checkbox is a legal statement.** In our lab, the instructor has confirmed that the licences qualify. With a customer, never tick it for them: it's their attestation, server by server.

10. Wait for **Connect server with Azure Arc** and **Software Assurance attestation** to turn green. You see **Connection and configuration successful!** Select **Finish**.

    ![Connection and configuration successful](../images/lab02/10-connected.png)

11. An **Azure Arc** icon is now in the taskbar, next to the clock. Select it: **Status: Connected**, with the server name, resource group, region and agent version.

    ![The Azure Arc status from the taskbar](../images/lab02/11-tray-status.png)

12. Check the same thing from **PowerShell as administrator**:

    ```powershell
    azcmagent show
    ```

    **Agent Status** should be **Connected**.

### Part C — Find your server in Azure

13. In the taskbar status, select **View machine in Azure**, or go to the [Azure portal](https://portal.azure.com) > **Azure Arc** > **Machines** > **WS25-VMnn**.

14. Look at **Overview** > **Essentials**: status **Connected**, location, operating system and version, agent version. Two lines matter for the next part:
    - **License type: Automatic VM activation, Licensed.** Your VM is activated by its Hyper-V host, which runs Datacenter.
    - **Azure benefits: Activated.** That's the attestation you made in step 9.

    ![The Arc-enabled server in the Azure portal](../images/lab02/12-portal-overview.png)

15. Select the **Capabilities** tab. **Hotpatch** shows **Not enrolled**: you turn it on in Lab 3. Note the banner at the top: Hotpatch is free for Windows Server 2025.

16. Open **Operations** > **Updates** (Azure Update Manager) > **Check for updates**. After a few minutes you see the missing updates. **Don't install them now**: Lab 3 needs them.

17. Open **Settings** > **Extensions**. This is how Azure pushes extra capabilities to the server (monitoring, Defender, scripts) without anyone signing in to it.

### Part D — Check the Azure benefits

Why does this matter? A customer with **Software Assurance** or **subscription licences** gets a set of Azure management services for their Arc servers **at no extra cost**. But only after they **attest** it, server by server: Arc doesn't guess it from the licence. You did this in step 9, during onboarding.

What the attestation unlocks:

| Service | Used in lab |
| --- | --- |
| Azure Update Manager | 2, 3 |
| Azure Machine Configuration | 4 |
| Change Tracking and Inventory | 6 |
| Windows Admin Center in Azure | 8 |
| Best Practices Assessment | 8 |
| Remote Support | 8 |
| Azure Site Recovery configuration, Network HUD, Azure File Sync discount | — |

18. In the portal, open your machine > **Licenses** > **Windows Server**.

19. Under **License details**, check that **License status** is **Licensed** and **Arc agent status** is **Connected**. Only licensed, connected servers are eligible.

20. Under **Azure benefits**, **Activate Azure benefits** is already ticked, from the attestation in the wizard. On a server onboarded without it, you tick it here and select **Confirm**. The benefits show as **Activated** within about 10 minutes.

    ![Licenses > Windows Server: licensed, connected, Azure benefits active, pay-as-you-go greyed out](../images/lab02/13-licenses.png)

21. Look at **Pay-as-you-go** on the same page. It's greyed out: **Cannot activate Pay-as-you-go because machine must be unlicensed to be eligible.** Pay-as-you-go is the other route to the same benefits, for servers without a licence: Windows Server is billed monthly on the Azure subscription.

22. To activate many servers at once, a customer uses **Azure Arc** > **Licenses** > **Azure Benefits - Windows Server**, selects the servers and **Activate benefits**.

**Still billed after activation:** Log Analytics ingestion (Change Tracking, Best Practices Assessment, Azure Monitor), the Azure Site Recovery service itself, storage and networking. **Hotpatch** isn't part of this programme: it's available to every Arc-enabled Windows Server 2025, with or without Software Assurance.

### Check yourself

- Which port must be open outbound for Arc to work? (TCP 443.)
- What happens to the server's workloads if the internet link drops? (Nothing. The server keeps running; Azure just loses visibility until it reconnects.)
- Your customer's servers have no Software Assurance. How can they still get the Azure benefits? (Pay-as-you-go licensing through Arc.)

### Customer talking points

- **Built into Windows Server 2025:** Azure Arc Setup connects a server in about 10 minutes, with no script. For hundreds of servers, the portal generates a script to deploy at scale.
- **One control plane** for servers in the datacenter, at the edge and in other clouds: same portal, same RBAC, same tags, same policy.
- **Software Assurance pays off in Azure:** attest once per server and get Update Manager, Machine Configuration, Change Tracking, Windows Admin Center in Azure and more, at no extra cost.
- Connecting a server to Arc is free; some services you turn on afterwards are billed. Check current pricing before quoting a number.
- Good opening question: "How many tools do you use today to patch and inventory your servers?"

---

[← Lab 1](01-windows-admin-center.md) · [Overview](../README.md) · [Lab 3 →](03-hotpatching-with-azure-arc.md)
