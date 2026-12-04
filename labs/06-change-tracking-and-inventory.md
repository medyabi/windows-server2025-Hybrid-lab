# Lab 6: Change Tracking and Inventory (45 min + 30 to 60 min wait)

[← Lab 5](05-azure-monitor.md) · [Overview](../README.md) · [Lab 7 →](07-microsoft-defender-for-cloud.md)

In this lab you get a live inventory of your server (software, services, files, registry) and you catch a change someone made. It answers the classic incident question: "what changed on this server last night?"

**What is it?** Change Tracking and Inventory keeps a record of what's installed and running on each server, and logs **every change** with a timestamp. Think of it as a CCTV camera on the server's configuration. It uses the **Azure Monitor Agent** and sends its data to a **Log Analytics workspace**.

> **Cost note:** the service is included in the Azure benefits (Lab 2, Part D). The **Log Analytics ingestion** it generates is still billed.

### Part A — Create your Log Analytics workspace

Change Tracking stores its data in a Log Analytics workspace. You create your own, in your own resource group. Skip this part if you already created it in Lab 5, Part C.

1. Open your machine: **Azure Arc** > **Machines** > **WS25-VMnn** > **Operations** > **Change tracking**. The page asks for a **Data Collection Rule** and a **Log Analytics Workspace**.

   ![Enable change tracking and inventory with AMA](../images/lab06/01-enable-page.png)

   The workspace list may offer a **DefaultWorkspace-…** in **defaultresourcegroup-weu**. **Don't use it:** it's outside your resource group and your region (you don't have rights on it), and everyone's data would be mixed in it.

2. In another browser tab, search for **Log Analytics workspaces** > **Create**:
   - **Resource group:** your own, `MTSLab-mtsNN`.
   - **Name:** `MTSnn-WS`, for example `MTS03-WS`.
   - **Region:** **France Central**, like your server.

   ![Create the workspace: resource group, name and region](../images/lab06/02-workspace-basics.png)

3. Optional, on **Tags**: add `Environment : Hybrid`. Then **Review + Create**. The pricing tier is **Pay-as-you-go (Per GB 2018)**: you pay for the data ingested and kept. Select **Create**.

   ![Review + Create](../images/lab06/03-workspace-review.png)

4. After a minute, the workspace is **Active**, in **France Central**.

   ![The new workspace](../images/lab06/04-workspace-created.png)

### Part B — Turn on Change Tracking

5. Back on **Change tracking**, select **Refresh**. In **Data Collection Rule**, choose **New Default Data Collection Rule**. Don't pick the other rules in the list: `msvmi-…` collects the OpenTelemetry metrics of Lab 5, and `defaultazuremonitorworkspace-…` belongs to the Azure Monitor workspace.

   ![Choose New Default Data Collection Rule](../images/lab06/05-dcr-choices.png)

6. In **Log Analytics Workspace**, choose your `MTSnn-WS`. You see **Ready to enable**. Select **Enable**.

   ![Ready to enable, with your workspace](../images/lab06/06-ready-to-enable.png)

7. Stay on the page while it deploys. The portal creates the rule in **your** resource group and installs the **ChangeTracking-Windows** extension. You get **Deployment succeeded** and **Onboarded!! Kindly refresh the browser**. Press **F5**.

   ![Deployment succeeded: onboarded](../images/lab06/07-onboarded.png)

8. **Change tracking** now shows **0** changes: **No changes detected in this time window**. That's normal. The service first takes a reference inventory; only what changes **after** it is listed.

   ![No changes yet, right after enabling](../images/lab06/08-no-changes-yet.png)

### Part C — Make a change and catch it

9. Wait **15 to 30 minutes**, then open **Operations** > **Inventory**. When **Software** and **Windows Services** list items, the first inventory has arrived. Find **Windows Admin Center**, which you installed in Lab 1.

10. On your VM, in **PowerShell as administrator**, act like an admin "doing something at night":

    ```powershell
    Stop-Service -Name Spooler
    Set-Service  -Name Spooler -StartupType Disabled
    Install-WindowsFeature -Name Telnet-Client
    ```

    ![Stopping and disabling Print Spooler, adding Telnet Client](../images/lab06/09-make-changes.png)

11. Also install a small program, to see a **software** change:

    ```powershell
    winget install 7zip.7zip
    ```

    The first time, answer **Y** to accept the Microsoft Store source terms.

    ![Installing 7-Zip with winget](../images/lab06/10-install-7zip.png)

12. Wait about **30 minutes**, then **Refresh** on **Change tracking**. **Print Spooler** shows up as **Modified**, category **Windows Services**, with the time. Select **View** in **Change history** to see the old and new values (state, startup type).

    ![Three service changes detected, including Print Spooler](../images/lab06/11-changes.png)

    You may also see services you didn't touch, like **Smart Card Device Enumeration Service**: Windows starts and stops some services on its own. That's real life too, and why you filter. Telnet Client is a Windows **feature**, not installed software, so it doesn't show up.

    The next day, our server showed **40 changes**: 39 **Modified** (services Windows changes on its own, like `WaaSMedicSvc`) and 1 **Added**.

    ![40 changes after a day](../images/lab06/12-changes-next-day.png)

13. Switch the view from **List view** to **Graph view**: you see the changes by type (**Events**, **Files**, **Registry**, **Software**, **Windows Services**) and by hour. A spike at an odd hour is where an investigation starts.

    ![Graph view: changes by type and by hour](../images/lab06/13-graph-view.png)

14. Back in **List view**, select the **Added** tile: **7-Zip 26.06 (x64 edition)**, category **Software**. Software is collected less often than services, so it can take longer to show up than the Spooler change.

    ![7-Zip detected as added software](../images/lab06/14-software-added.png)

15. Select **Log Analytics** in the toolbar: it opens **Logs** on your workspace. Run (KQL mode):

    ```kql
    ConfigurationChange
    | where TimeGenerated > ago(24h) and SvcName == "Spooler"
    ```

    Expand the **WindowsServices / Modified** row: **SvcPreviousState** Running, **SvcState** Stopped, **SvcPreviousStartupType** Auto, **SvcStartupType** Disabled, the account and the executable path. That's the evidence an investigation needs.

    ![The Print Spooler change in KQL, with before and after values](../images/lab06/15-kql-spooler.png)

16. Now ask the same question in plain English: turn on **Agent** and type **Recent Print Spooler changes**. The **Observability Agent** writes and runs the query for you, then shows a table with the state and startup type **before and after**, and explains what it means.

    ![The Observability Agent answers "Recent Print Spooler changes"](../images/lab06/16-agent-spooler.png)

    It then suggests next questions, like **Check other changes on WS25-VMnn** or **Show Windows event logs near that time**. AI-generated answers can be wrong: check them against the data, as you did in step 15.

17. Optional: in **Change tracking** > **Settings**, add a file path to watch, for example `C:\LabConfig\*.ini`, then create and edit a file there.

18. Put things back:

    ```powershell
    Set-Service -Name Spooler -StartupType Automatic
    Start-Service -Name Spooler
    Uninstall-WindowsFeature -Name Telnet-Client
    winget uninstall 7zip.7zip
    ```

### Check yourself

- Why does the page show 0 changes right after you enable it? (It first takes a reference inventory; only later changes are listed.)
- Where does Change Tracking send its data? (Through the Azure Monitor Agent and a Change Tracking DCR, to a Log Analytics workspace.)
- Why does the security team like this? (A change that shouldn't have happened is visible with a time and a server name: the start of an investigation.)

### Customer talking points

- An always-on **inventory and change log** for every server, like a CMDB that updates itself.
- Faster troubleshooting: "it worked yesterday" becomes a list of exact changes, with before and after values.
- **Ask in plain English:** the Observability Agent turns "what changed on this server?" into the right query and explains the answer.
- **Included** with Software Assurance or subscription licences through Windows Server Management enabled by Azure Arc; only ingestion is billed.
- Good opening question: "When an application breaks, how long does it take to find what changed?"

---

[← Lab 5](05-azure-monitor.md) · [Overview](../README.md) · [Lab 7 →](07-microsoft-defender-for-cloud.md)
