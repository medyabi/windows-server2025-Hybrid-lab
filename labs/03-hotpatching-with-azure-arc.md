# Lab 3: Hotpatching with Azure Arc (45 min)

[← Lab 2](02-azure-arc-onboarding-and-azure-benefits.md) · [Overview](../README.md) · [Lab 4 →](04-azure-policy-and-machine-configuration.md)

In this lab you turn on **Hotpatch** for your server and install security updates with **no reboot**. For a customer running 24/7 workloads, this is the feature that gets attention.

**What is Hotpatch?** A normal security update replaces files on disk, so the server must restart to load them. A hotpatch changes the code **in memory**, while it runs. Think of changing a tyre while the car keeps driving.

Hotpatch follows a **quarterly rhythm**:

- **Baseline months:** January, April, July, October. A full cumulative update. **Restart required.**
- **Hotpatch months:** the other eight months. Security updates only. **No restart.**

So instead of 12 reboots a year, the server restarts about 4 times.

**What does it need?** Windows Server 2025 Standard or Datacenter, connected to Azure Arc (Lab 2), with **virtualization-based security (VBS)** running. On Hyper-V that means a **Generation 2** VM with **Secure Boot**, which your VM has. But VBS itself is **off by default**, so you turn it on first.

### Part A — Check the prerequisites in Azure

1. In the [Azure portal](https://portal.azure.com), open your machine: **Azure Arc** > **Machines** > **WS25-VMnn**.
2. On **Overview**, select the **Capabilities** tab. The **Hotpatch** card shows **Not enrolled**.

   ![The Capabilities tab, with Hotpatch not enrolled](../images/lab03/01-capabilities-not-enrolled.png)

3. Select the **Hotpatch** card. A pane opens on the right. Look at **VBS Status**: it's **Off**, and the checkbox **Receive monthly Hotpatch updates** is greyed out. Azure won't let you enroll a server that can't receive hotpatches.

   ![VBS is off, so Hotpatch can't be enabled yet](../images/lab03/02-vbs-off.png)

   Keep the portal open.

### Part B — Turn on VBS on the server

4. On your VM, open **PowerShell as administrator** and check VBS:

   ```powershell
   Get-CimInstance -Namespace root/Microsoft/Windows/DeviceGuard -ClassName Win32_DeviceGuard |
     Select-Object -ExpandProperty VirtualizationBasedSecurityStatus
   ```

   **0** means off, **1** means enabled but not running yet, **2** means running. Your VM returns **0**.

   ![VBS status 0: not enabled](../images/lab03/03-check-vbs.png)

5. Turn VBS on, then restart:

   ```powershell
   New-ItemProperty -Path 'HKLM:\System\CurrentControlSet\Control\DeviceGuard' -Name 'EnableVirtualizationBasedSecurity' -PropertyType DWord -Value 1 -Force
   Restart-Computer
   ```

   ![Turning on VBS, then restarting](../images/lab03/04-enable-vbs.png)

   Your Remote Desktop session closes. Wait a minute, then reconnect.

6. Run the check from step 4 again. It now returns **2**: VBS is running.

   > With customers, VBS is usually turned on with **Group Policy** or **Intune** (Device Guard settings), not one server at a time. And it's worth it beyond Hotpatch: Credential Guard and memory integrity rely on it too.

### Part C — Enroll the server in Hotpatch

7. Back in the portal, select **Refresh** and open the **Hotpatch** pane again. **VBS Status** is now **On**. The portal reads it from the Arc agent about every 5 minutes, so refresh again if it still shows Off.

   ![VBS is on](../images/lab03/05-vbs-on.png)

8. Tick **Receive monthly Hotpatch updates**. **Enable hotpatching** turns **On**. Select **Confirm**.

   ![Hotpatch ticked, then Confirm](../images/lab03/06-enroll.png)

9. A notification shows **Enrollment in progress**: it can take up to 10 minutes. Then **Enrollment succeeded**.

   ![Enrollment succeeded](../images/lab03/07-enrollment-succeeded.png)

10. Select **Refresh** on the machine. The **Hotpatch** card now shows **Enabled**.

    ![Hotpatch enabled on the Capabilities tab](../images/lab03/08-hotpatch-enabled.png)

### Part D — Set up Azure Update Manager

Hotpatch decides **how** updates install. **Azure Update Manager** decides **when**, and shows you what's missing.

11. On the machine, open **Operations** > **Updates**, then **Update settings**.
12. In **Change update settings**, set:
    - **Periodic assessment:** **Enable**. Azure checks the server for missing updates every 24 hours, so the portal is always current.
    - **Hotpatch:** already **Enable (current)**, from Part C.
    - **Patch orchestration:** **Not available**. The banner explains why: patch orchestration only applies to Azure VMs, not to Arc-enabled servers.

    ![Change update settings: periodic assessment on, Hotpatch on](../images/lab03/09-update-settings.png)

13. Select **Save**. You get **Update settings changed successfully**.

    ![Update settings saved](../images/lab03/10-settings-saved.png)

### Part E — Install updates without a reboot

14. Go back to **Overview** > **Capabilities**. Hotpatch shows **Enabled**, and the **Updates** card now shows how many updates are pending, thanks to the periodic assessment.

    ![Hotpatch enabled and one pending update](../images/lab03/11-pending-update.png)

15. Open **Operations** > **Updates**. At the top you see your settings: **Periodic assessment: Yes**, **Patch orchestration: N/A**, **Hotpatch: Enabled**. Below, the missing updates, with a **Reboot required** column for each one. Select **Check for updates** if you want a fresh assessment.

    ![Recommended updates, with the Reboot required column](../images/lab03/12-recommended-updates.png)

    > **Read the Reboot required column.** It's the heart of this lab. A hotpatch, like a Defender definition update, shows **Never reboots**. A baseline cumulative update shows **Can request reboot**. In our screenshot, taken on 2 December, the only pending update is a Defender definition update: the December hotpatch comes out on Patch Tuesday, 8 December.

16. Select **One-time update**. On **Machines**, your server is selected, with its pending updates. Select **Next**.

    ![One-time update: the machine is selected](../images/lab03/13-one-time-machines.png)

17. On **Updates**, keep **All classifications**. Check the preview: **Reboot status** shows **NeverReboots**. Select **Next**.

    ![The updates to install, with their reboot status](../images/lab03/14-one-time-updates.png)

18. On **Properties**, open **Reboot option**:
    - **Reboot if required:** the default, and what customers use in production.
    - **Never reboot:** choose this one. It proves the point: if a hotpatch installs with this option, the server never needed a reboot.
    - **Always reboot:** restarts even when nothing requires it.

    Keep the **Maintenance window** as proposed, then **Next**.

    ![Reboot option: Reboot if required, Never reboot, Always reboot](../images/lab03/15-reboot-option.png)

19. On **Review + install**, check **Reboot option: Never Reboot**, then select **Install**.

    ![Review + install](../images/lab03/16-review-install.png)

20. You get **Install updates request submitted**. Track it in **History**.

    ![Install updates request submitted](../images/lab03/17-submitted.png)

21. Open the **History** tab. You see every operation on the server: the **Assessment** runs (periodic or manual) and your **Installation**. Wait until it shows **Succeeded**, then select the operation ID to see each update installed.

    ![The History tab](../images/lab03/18-history.png)

22. Check on the VM that it didn't restart:

    ```powershell
    (Get-Date) - (Get-CimInstance Win32_OperatingSystem).LastBootUpTime
    ```

    The uptime goes back to your VBS restart in Part B, not to the update.

> **If no hotpatch shows, or an update asks for a reboot:** hotpatches come out on Patch Tuesday (the second Tuesday of the month), in hotpatch months only. In a baseline month (January, April, July, October), or if the server installed a normal cumulative update outside the cycle, it gets regular updates until the next baseline, then hotpatches again. That's a real-world lesson too: Hotpatch works when servers stay on the baseline.

### Check yourself

- How many restarts a year does a hotpatched server need for security updates? (About 4, in baseline months.)
- Why couldn't you enroll the server at first? (VBS was off. Hotpatch needs VBS running, and Windows Server 2025 doesn't turn it on by default.)
- Who decides **when** updates install on an Arc-enabled server: Hotpatch or Update Manager? (Update Manager, with its schedules. Hotpatch decides that most of them need no reboot.)

### Customer talking points

- **From 12 to about 4 reboots a year** for security updates, on servers in their own datacenter.
- **No extra cost:** the portal says it, Hotpatch is free for Arc-enabled Windows Server 2025 Standard and Datacenter, on Hyper-V, VMware or any other platform.
- Patches land **the day they're released**, instead of waiting for the next maintenance window. Shorter exposure to known vulnerabilities.
- The one prerequisite to plan is **VBS**: Gen 2 VMs or UEFI hardware with Secure Boot, turned on by policy across the estate.
- It's a strong reason to **move to Windows Server 2025 and connect to Arc** in the same project.

---

[← Lab 2](02-azure-arc-onboarding-and-azure-benefits.md) · [Overview](../README.md) · [Lab 4 →](04-azure-policy-and-machine-configuration.md)
