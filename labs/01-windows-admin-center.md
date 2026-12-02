# Lab 1: Windows Admin Center (45 min)

[← Overview](../README.md) · [Lab 2 →](02-azure-arc-onboarding-and-azure-benefits.md)

By the end of this lab you manage your server from a web browser, with no MMC consoles and no RDP. That's the demo customers remember.

**What is Windows Admin Center (WAC)?** It's a free, browser-based management tool for Windows Server. You install a small **gateway** on one machine, and from there you manage servers, clusters and PCs over the network. Think of it as Server Manager, Event Viewer, Device Manager and PowerShell, all in one browser tab.

**Where do you get it?** From the Microsoft **Evaluation Center**. You fill in a short form once, then you download the installer. It's free: the form only registers you for the download.

### Part A — Download Windows Admin Center

1. Sign in to your lab VM (**WS25-VMnn**) with Remote Desktop, as your **mtsNN** account.
2. Open **Microsoft Edge** on the VM and go to the Windows Admin Center page of the Evaluation Center:

   [https://www.microsoft.com/evalcenter/download-windows-admin-center](https://www.microsoft.com/evalcenter/download-windows-admin-center)

3. Microsoft asks you to register first, on a page titled **Get started with Windows Admin Center**. Fill in the form with your own details, then submit it. You're taken to the download page.

   ![The Windows Admin Center registration form on Microsoft's site](../images/lab01/01-register-form.png)

4. On the download page, under **English** > **Windows Admin Center**, select **Download now**. The file is about **385 MB** and is named like `WindowsAdminCenter2611.exe`. The 4 digits are the version: **2611** means year 26, month 11.

   ![The download page in the Evaluation Center, with the installer downloading](../images/lab01/02-download-page.png)

   > The other option, **Windows Admin Center in Azure**, is a different product: it runs from the Azure portal and needs no gateway on your network. You'll use it in Lab 8.

### Part B — Install Windows Admin Center

5. Open the **Downloads** folder and run the `.exe`. Accept the **User Account Control** prompt, then select **Next** on the welcome page.

6. **Choose your Windows Admin Center mode.** This is new in the v2 installer, and you can only change it by reinstalling:
   - **Administration Mode:** a light gateway for day-to-day administration. No database, about 10 managed servers, one connection at a time. **Choose this one.**
   - **Virtualization Mode:** a central gateway for Hyper-V, clusters and storage at scale, with its own PostgreSQL database, up to 1,000 servers and role-based access for teams. It needs a dedicated server.

   ![The two Windows Admin Center modes in the installer](../images/lab01/03-mode.png)

7. **Select installation mode:** keep **Express setup**. On Windows Server, it sets up remote access on port **443** and opens the firewall for it.

   ![Express setup selected](../images/lab01/04-express-setup.png)

8. **Select TLS certificate:** choose **Generate a self-signed certificate (expires in 60 days)**. That's fine for a lab. In production, the customer uses a certificate from their own certificate authority.

   ![Self-signed certificate selected](../images/lab01/05-tls-certificate.png)

9. **Automatic updates:** keep **Install updates automatically (recommended)**.

   ![Automatic updates turned on](../images/lab01/06-automatic-updates.png)

10. **Send diagnostic data to Microsoft:** keep **Required diagnostic data**, then **Next**.

11. **Ready to Install:** read the summary before you select **Install**. You should see **Express setup**, **HTML Form Login**, **Remote access**, external port **443**, the self-signed certificate, and your VM's name as the address.

    ![The summary before installing](../images/lab01/07-ready-to-install.png)

12. The installation takes a few minutes. Select **Finish**. A **Windows Admin Center** shortcut is now on the desktop.

    ![Installation complete](../images/lab01/08-finish.png)

### Part C — Sign in and take the tour

13. Double-click the **Windows Admin Center** shortcut. Edge opens `https://ws25-vmnn` (your VM's name).

14. Edge warns **Your connection isn't private** (`NET::ERR_CERT_AUTHORITY_INVALID`). That's expected: the certificate is self-signed, so no authority vouches for it. Select **Advanced** > **Continue to ws25-vmnn (unsafe)**.

    ![The certificate warning, with Continue to ws25-vm01 (unsafe)](../images/lab01/09-certificate-warning.png)

   > This warning is exactly what a customer sees in a proof of concept. The fix in production is a certificate from a trusted authority, and that's a good conversation to have.

15. Sign in with your VM account, `WS25-VMnn\mtsNN`, and its password.

    ![The Windows Admin Center sign-in page](../images/lab01/10-sign-in.png)

16. Under **All connections**, your server is already listed as **ws25-vmnn [Gateway]**, managed as your account. Select it.

    ![All connections, with the gateway server listed](../images/lab01/11-all-connections.png)

17. Look at the **Overview**: computer name, Windows Server 2025 Datacenter, memory, disk, processors, Defender status. The live charts for CPU, memory and network are further down the page. Then try these tools in the left menu:
    - **Events**, **Services**, **Processes**: what you would normally do in three different consoles.
    - **PowerShell**: a remote PowerShell session in the browser.

    ![The server overview in Windows Admin Center](../images/lab01/12-overview.png)

   > If you see **This server has a reboot pending**, restart the VM when you've finished this lab, with **Restart** at the top of the Overview page.

18. Make real changes from Windows Admin Center:
    - **Roles & features** > tick **Windows Server Backup** > **Install**.
    - **Firewall** > **Incoming rules** > **New rule**: allow **TCP 8080**, name it `Lab - TCP 8080`.
    - **Updates**: look at what's available, with **MSRC Severity** and **Reboot required** for each update. **Don't install them now**: in Lab 3 you install updates with Hotpatch, without a reboot.

    ![The Updates tool, listing the available updates](../images/lab01/13-updates.png)

19. Open **Azure hybrid center** in the left menu and look at the services offered. You'll connect this server to Azure Arc in Lab 2.

### Check yourself

- Why does a customer need only **one** Windows Admin Center gateway for many servers?
- Which mode would you propose to a customer with 200 Hyper-V hosts and a team of admins? (Virtualization Mode.)
- What would you change before putting Windows Admin Center in production? (A trusted certificate, and who's allowed to sign in.)

### Customer talking points

- Windows Admin Center is **included with Windows Server** at no extra cost. No agent is installed on the managed servers.
- **Two modes:** Administration Mode for an admin's day-to-day work, Virtualization Mode for a central, multi-admin gateway that manages Hyper-V and clusters at scale.
- It replaces most of the MMC tools and works great for **Server Core**, where there's no desktop to RDP into.
- It's the easy on-ramp to hybrid: from the same browser, connect servers to **Azure Arc**, backup and monitoring.
- Good opening question: "How do your admins manage servers today: RDP to each one?"

---

[← Overview](../README.md) · [Lab 2 →](02-azure-arc-onboarding-and-azure-benefits.md)
