# Lab 5: Azure Monitor (60 min + 30 min wait)

[← Lab 4](04-azure-policy-and-machine-configuration.md) · [Overview](../README.md) · [Lab 6 →](06-change-tracking-and-inventory.md)

In this lab you see your server's performance in Azure, in ready-made Grafana dashboards, down to each process. Then you collect its event logs and query them. That's the answer to "what replaces SCOM for our hybrid servers?"

**How does it work?** Three pieces work together:

- **Azure Monitor Agent (AMA):** an Arc extension that collects data on the server.
- **Data collection rule (DCR):** says **what** to collect (counters, event logs) and **where** to send it.
- **The destination:** an **Azure Monitor workspace** for metrics (OpenTelemetry, Prometheus format), and a **Log Analytics workspace** for logs and events, queried with **KQL**.

Think of the agent as a postman, the DCR as the delivery list, and the workspaces as two mailboxes: one for numbers, one for letters.

> **Cost note:** Azure Monitor isn't part of the Azure benefits. The OpenTelemetry performance counters and the Grafana dashboards are **at no additional cost**; Log Analytics **ingestion is billed** per GB. In the lab, keep collection small.

### Part A — Turn on monitoring

1. Open your machine: **Azure Arc** > **Machines** > **WS25-VMnn** > **Monitoring** > **Monitor**. The server is **Connected**, but the banner says **Monitoring isn't enabled by default for Azure Arc VMs**. Select **Configure**.

   ![Monitor: unlock performance insights](../images/lab05/01-unlock-insights.png)

2. **Configure monitor**, **Capabilities** tab:
   - **Enable detailed metrics:** **OpenTelemetry metrics** ticked. A new **Azure Monitor workspace** and a new **Data Collection Rule** are proposed, in your server's region.
   - **[Classic] Log-based metrics:** leave it unticked. That's the old way, through Log Analytics, and it's billed.
   - **Dashboards with Grafana:** included, at no additional cost.
   - **Enable recommended alerts:** keep it ticked: 7 OpenTelemetry alert rules, with an email to you.

   ![Configure monitor: OpenTelemetry metrics, DCR, Grafana and alerts](../images/lab05/02-configure.png)

3. Optional: select **Customize infrastructure monitoring** to see what's collected. **Performance counters** (filesystem, disk, memory, network, CPU, uptime) and **per process metrics** (CPU, memory, disk I/O, threads, handles of each process). Close the pane.

   ![Customize configuration: the metrics collected](../images/lab05/03-customize.png)

4. Select **Review + enable**, check the summary, then **Enable**.

   ![Review + enable](../images/lab05/04-review-enable.png)

5. The page shows **Onboarding in progress**, and the charts show **No data returned**. The portal installs the Azure Monitor Agent extension and creates the DCR and the workspace. It takes a few minutes.

   ![Onboarding in progress, no data yet](../images/lab05/05-onboarding.png)

6. The notification turns to **Onboarding successful**. Data then takes **15 to 30 minutes** to arrive: be patient, it's normal.

   ![Onboarding successful](../images/lab05/06-onboarding-successful.png)

### Part B — Read the performance

7. Back on **Monitor** > **Overview**, select **Refresh**. **Availability** and **CPU Utilization %** now draw their first points, on the right of the chart.

   ![The first metrics on the Monitor page](../images/lab05/07-metrics.png)

8. Open the **Dashboards** tab. Three **featured dashboards** are ready, based on Azure Managed Prometheus: **Default Metrics**, **Detailed Metrics** and **Process Monitoring**.

   ![Featured Grafana dashboards](../images/lab05/08-dashboards-gallery.png)

9. Open **OpenTelemetry - Default Metrics**: up time, average CPU and memory, then a chart per resource. Some tiles show **No data** for a while; refresh after a few minutes.

   ![The Default Metrics dashboard](../images/lab05/09-default-metrics.png)

10. Open **OpenTelemetry - Process Monitoring**. Here you see **which process** uses the CPU and since when: on our server, `msedge.exe` (the browser you're using for the lab), then `svchost.exe` and `dwm.exe`. You also see the monitoring agent's own processes, `metricsextension.native.exe` and `azureotelcollector.exe`.

    ![Top CPU utilization and CPU time by process](../images/lab05/10-process-cpu.png)

    ![Thread count and up time by process](../images/lab05/11-process-threads.png)

11. Optional: select **Save As** to keep a copy of a dashboard in your resource group, and find it under **Dashboards with Grafana** > **Saved dashboards**. The first time, the portal registers the **Microsoft.Dashboard** resource provider for the subscription.

    ![Saved dashboards](../images/lab05/12-saved-dashboards.png)

12. Search for **Data collection rules** and open the one named `msvmi-<region>-ws25-vmnn`. In **Data sources**, there's one line: **Otel Performance Counters**, sent to the Azure Monitor workspace. No event logs yet: that's Part C.

    ![The DCR created for you: performance counters only](../images/lab05/13-dcr.png)

### Part C — Collect event logs and query them

Metrics tell you **that** something is wrong. Event logs tell you **why**. They go to a **Log Analytics workspace**, which you also need for Labs 6 and 8.

13. Create a **Log Analytics workspace** named `law-mtsNN` in your resource group, in the same region as your server.
14. Search for **Data collection rules** > **Create**:
    - Name `dcr-events-mtsNN`, your resource group and region, platform **Windows**.
    - **Resources:** add your Arc server.
    - **Collect and deliver:** add a data source **Windows Event Logs**, select **System** and **Application** with levels **Critical**, **Error** and **Warning**. Destination: your Log Analytics workspace.
15. On your VM, in **PowerShell as administrator**, write a test error event:

    ```powershell
    New-EventLog -LogName Application -Source PresalesLab -ErrorAction SilentlyContinue
    Write-EventLog -LogName Application -Source PresalesLab -EventId 999 -EntryType Error -Message "Presales lab test error"
    ```

    ![Writing a test error to the Application log](../images/lab05/14-test-event.png)

16. After about 10 minutes, open your workspace > **Logs**, switch to **KQL mode**, and run:

    ```kql
    Heartbeat
    | where TimeGenerated > ago(1h)
    | summarize LastSeen = max(TimeGenerated) by Computer

    Event
    | where Source == "PresalesLab"
    | project TimeGenerated, Computer, EventID, RenderedDescription
    ```

17. Try the **Observability Agent** too: on your machine, open **Monitoring** > **Logs**. With **Agent** turned on, ask in plain English, for example **Show recent errors**. It writes and runs the queries for you.

    ![The Observability Agent in Logs](../images/lab05/15-observability-agent.png)

    If you ask before steps 13 and 14, the agent says so itself: the machine is **Connected** and healthy, but it needs **the Log Analytics workspace that collects the events** to find Windows event log errors.

    ![The agent finds no log errors yet and asks for a Log Analytics workspace](../images/lab05/16-agent-no-logs.png)

    > **Why?** The OpenTelemetry metrics from Part A go to the Azure Monitor workspace, not to Logs. Finish steps 13 and 14, wait 10 minutes, then ask again: your `PresalesLab` test error should come up.

18. From the `Event` query, select **New alert rule**. Create an alert that fires when the count is greater than 0, with an action group that emails you. Write the test event again and wait for the mail.

### Check yourself

- Where do the OpenTelemetry metrics go, and where do event logs go? (Metrics: the Azure Monitor workspace. Logs: the Log Analytics workspace.)
- What decides which events are collected: the agent or the DCR? (The DCR. One DCR can target many servers.)
- Why can the dashboard show **No data** right after onboarding? (Data takes 15 to 30 minutes to start flowing.)

### Customer talking points

- **One monitoring platform** for Azure VMs and on-premises servers, with the same dashboards, queries and alerts.
- **Ready-made Grafana dashboards at no additional cost**, down to each process, with no Grafana server to run.
- A modern path off **SCOM** for hybrid servers: no management servers or SQL databases to run.
- **AI built in:** the Observability Agent answers questions about the server's telemetry in plain language.
- The cost model: performance counters to the Azure Monitor workspace at no additional cost; **logs billed per GB ingested**. Help the customer size it: collect what they will act on, not everything.
- Good opening question: "How do you know a server is in trouble before users call?"

---

[← Lab 4](04-azure-policy-and-machine-configuration.md) · [Overview](../README.md) · [Lab 6 →](06-change-tracking-and-inventory.md)
