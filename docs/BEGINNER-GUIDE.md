# Detailed guide

A short version is in the [quick start](QUICK-START.md).

This guide installs a clock, weather, and optional stock list on the Kindle using the [Kindle Dashboard](https://github.com/JohnBumstead/kindle-dashboard) plugin. The plugin does **not** include an AI assistant.

It applies to an **original Kindle Paperwhite (2012)**, also called **PW1** or **Kindle Paperwhite (5th Generation)**, Wi-Fi, running firmware **5.x** such as **5.6.1.1**, starting out **not jailbroken**.

If the Kindle is a different model or firmware, stop and use the [Kindle Modding jailbreak wizard](https://kindlemodding.org/jailbreak-wizard.html). The route changes by model and version.

---

## Time and risks

The work itself is often about **two hours**, plus charging time. Each firmware change takes several minutes.

- **Unplugging or interrupting the Kindle during a firmware update** can leave it unable to start. This guide states when to leave the cable connected and when to unplug.
- The current Kindle Modding method can **get stuck in a download loop** on this 2012 Paperwhite at firmware 5.6.1.1. That is a known problem. Stop retrying and use the route below.
- Stop if a menu item is greyed out or a success message does not appear.
- Jailbreaking is a community process on a device you own. It is not an Amazon feature, and Amazon does not support it. The risk is yours.
- This is not a factory reset, and books are usually left in place. Copy them to the computer first anyway.

The usual Kindle reading apps stay available. The dashboard can be removed by deleting one folder. To remove the jailbreak, follow [Kindle Modding’s unjailbreaking page](https://kindlemodding.org/jailbreaking/faq/unjailbreaking.html).

---

<a id="check-model"></a>
## Will this work on my Kindle?

Check these in order.

**1. Is it an original Kindle Paperwhite from 2012?**

Look at the back of the device, and check [Amazon’s page for identifying your Kindle](https://www.amazon.com/gp/help/customer/display.html?nodeId=GKMQC26VQQMM8XSW) (use the “Identify Your Kindle E-Reader” link on that page). The tested device is the first Paperwhite, also called PW1 or 5th Generation. The case model is often **EY21**.

- **No, it is a later Paperwhite, a Kindle Oasis, a Scribe, a basic Kindle from another year, or it is unclear.** Stop. Use the [Kindle Modding wizard](https://kindlemodding.org/jailbreak-wizard.html). Do not follow the firmware downgrade in this guide. That method is for this model only.
- **Yes.** Go to question 2.

**2. What firmware is it on?**

On this Paperwhite, from the Home screen: tap the **Menu** icon (the three lines), tap **Settings**, tap the **Menu** icon again, then tap **Device Info**. Write down the firmware version. Amazon documents those same menu names for this model.

- **It says 5.6.1.1, or another 5.x version in that family, and the Kindle is not jailbroken yet.** This guide applies. Continue.
- **KOReader is already installed, and only the dashboard is needed.** Skip to [Part 7: Install Kindle Dashboard](#install-dashboard).
- **The Kindle is already jailbroken, but KOReader is not installed yet.** Skip to [Part 6: Install KOReader](#install-koreader).
- **The version is much newer than 5.6.x, or the menus do not match.** Stop and use the [wizard](https://kindlemodding.org/jailbreak-wizard.html).

**3. Did a newer jailbreak already get stuck in a loop?**

On this model at 5.6.1.1, the current Kindle Modding method can stop on a download with a mangled name such as `script%3EWinterbreak2.mobi`. If that happened, stop retrying. Start at [Part 2](#part-2-turn-on-airplane-mode-and-back-up-your-books) and follow the downgrade route.

---

## What you need

- An original 2012 Kindle Paperwhite, as checked above, and its USB cable.
- A Mac or Windows computer, with a few hundred megabytes free for the downloads, plus room to copy the books.
- A charged Kindle. Charge it first if it is low. Do not start a firmware change on a nearly empty battery.
- Wi-Fi later, for live weather or stock prices. The clock works without it. Keep Wi-Fi **off** (Airplane Mode **on**) during the jailbreak and firmware steps so the Kindle does not download an Amazon update during the work.
- Optional: a free [Finnhub](https://finnhub.io/) account if stock prices are wanted. The clock and weather work without it.

The software in this guide is free. Download files only from the official pages linked below.

---

<a id="download-plugin"></a>
## Downloading files from GitHub

[GitHub](https://github.com/) is a website where software is published. A file can be downloaded from it without an account, except when opening an Issue later.

Kindle Dashboard is at [github.com/JohnBumstead/kindle-dashboard](https://github.com/JohnBumstead/kindle-dashboard).

**How to get the dashboard file when that step is reached:**

1. Open the [latest release](https://github.com/JohnBumstead/kindle-dashboard/releases/latest). “Releases” are numbered, ready-to-use versions. **Releases** is also listed on the right side of the project page.
2. On that page, find **Assets**. That is the list of files for the release.
3. Download **kindledashboard.koplugin.zip**. That is the plugin. Do not use the green **Code** button for this, and skip any file named “Source code.”
4. Unzip it on the computer:
   - **Mac:** double-click the zip. A folder appears next to it.
   - **Windows:** right-click the zip and choose **Extract All**, then Extract.
5. There should now be a folder named exactly `kindledashboard.koplugin`, and inside it a file named `main.lua`. Leave that folder name as it is.

The same method is used later for KOReader: open its [Releases](https://github.com/koreader/koreader/releases) page, download one zip from Assets, and unzip it.

Some older jailbreak packages end in `.tar.xz` instead of `.zip`. On a Mac, try double-clicking (sometimes twice) until a zip appears inside. On Windows, [7-Zip](https://www.7-zip.org/) (free) can open those files: right-click, then extract, until the zip named in the instructions is found.

---

<a id="connect-usb"></a>
## How to plug in the Kindle and find its drive

Do this whenever a step says to connect the Kindle. The command line is not required.

1. If KOReader is open, leave it first (in KOReader: tap the top of the screen, then find **Exit**. Do not choose Restart or Power off). Wait until the normal Kindle Home or library screen is back. Plugging in while KOReader is still running can interrupt a copy. KOReader’s own install page warns about this.
2. Connect the USB cable to the Kindle and the computer.
3. If the Kindle asks whether to allow the computer, allow it.
4. Find the Kindle’s drive:
   - **Mac:** open **Finder**. In the sidebar, under Locations, click **Kindle**. (If it has another name, use that name.)
   - **Windows:** open **File Explorer**, then **This PC**. Click the Kindle drive.
5. A folder named **documents** should be visible. That window is the USB root. Many files in this guide go **next to** `documents`, not inside it, unless a step says to use the `documents` folder.
6. On Windows, show file name endings: in File Explorer, open the **View** tab or **View** menu and turn on **File name extensions**. Names like `.bin` and `.zip` are then visible. Hidden files are not needed for these steps.

**To unplug:**

- **Mac:** in Finder, click the eject symbol next to the Kindle in the sidebar. Wait until the drive disappears, then unplug the cable.
- **Windows:** right-click the Kindle drive and choose **Eject**, or use **Safely Remove Hardware** in the taskbar. Wait until the computer says it is safe, then unplug.

Unplugging while a file is copying can leave the file incomplete. If a later step says “leave the cable connected,” do not eject and do not unplug.

---

## Safety notes

- Charge first if the battery is low.
- Keep **Airplane Mode** on during firmware and jailbreak steps.
- Copy only one firmware `.bin` file to the Kindle at a time. Amazon states that copying more than one update file at once can make the update fail.
- Do not unplug, restart, or start a second update while a firmware installation is on screen.
- Stop if **Update Your Kindle** is greyed out or the screen shows an error. Do not try a different file at that point.
- Do not factory-reset the Kindle to fix a failed step unless someone experienced has said to. Kindle Modding states that a factory reset can make a jailbreak problem worse.
- The risk is yours.

---

## The route

On the tested 2012 Paperwhite, the newer Kindle Modding jailbreak method looped at firmware 5.6.1.1. What worked was: install Amazon’s official older firmware **5.3.3**, run the legacy NiLuJe jailbreak for firmware 5.0.x through 5.4.4.2, install the jailbreak hotfix, return to Amazon’s official **5.6.1.1**, then install MRPI, a refreshed developer certificate, and KUAL, then KOReader, then this plugin.

Kindle Modding’s overview states that, in general, firmware cannot be downgraded without a jailbreak already in place. This old Paperwhite is an exception: Amazon’s official 5.3.3 file can be installed on a stock PW1 that is still on 5.6.1.1, using the “keep the cable connected and hold the power button” method below. Do not use that downgrade on a newer Kindle.

---

<a id="charge-and-backup"></a>
## Part 1: Charge the Kindle

1. Charge the Kindle until it is as close to full as practical.
2. If the battery is only around half, keep charging before changing firmware.

On the tested Kindle, work continued at about 80% while the USB cable was left connected (the downgrade step keeps the cable in, so the Kindle can keep charging). If the battery is very low, wait longer.

**Stop if** the Kindle will not turn on, or it only shows an empty-battery or charging screen. Leave it on the charger until it boots normally. After a full drain, that can take a while (a common figure is 15 to 30 minutes; that was not timed on this device).

---

<a id="part-2-turn-on-airplane-mode-and-back-up-your-books"></a>
## Part 2: Turn on Airplane Mode and back up your books

1. If the Kindle is already in USB mode, [eject it](#how-to-plug-in-the-kindle-and-find-its-drive) and unplug it.
2. On the Kindle, tap **Home**.
3. Tap the **Menu** icon (three lines).
4. Tap **Settings**.
5. Tap **Airplane Mode** so it is **On**. If the screen says **Wireless** instead, choose **Turn Off Wireless**. The Wi-Fi symbol should disappear.

(After the 5.3.3 firmware is installed, the same setting may be spelled **Aeroplane Mode**. Use that switch the same way, and turn it back on if the update turned it off.)

6. Plug the Kindle into the computer again and open its drive.
7. Copy the whole **documents** folder to a safe place on the computer. That is the books. This is a files-only backup, not a full recovery image.
8. Later in the guide, if a **koreader** folder is also there, copy that too to back up settings and plugins.

**Stop if** the computer does not show a Kindle drive. Try another cable or USB port, and confirm the Kindle is awake and has allowed the computer. Do not continue until the `documents` folder is visible.

---

<a id="downgrade-533"></a>
## Part 3: Install Amazon’s official 5.3.3 firmware

This is a downgrade. It is the step that makes the legacy jailbreak possible on this model.

Get the file from Amazon, not from a random website.

- The official file is named `update_kindle_5.3.3.bin`.
- On 5 December 2026 it was still available on Amazon’s firmware server: [update_kindle_5.3.3.bin](https://s3.amazonaws.com/G7G_FirmwareUpdates_WebDownloads/update_kindle_5.3.3.bin).
- Amazon’s current [software updates](https://www.amazon.com/gp/help/customer/display.html?nodeId=GKMQC26VQQMM8XSW) and [previous updates](https://www.amazon.com/gp/help/customer/display.html?nodeId=GX3VVAQS4DYDE5KE) help pages no longer list 5.3.3 for this model (they list 5.6.1.1 as the current Paperwhite 5th Generation file). If the official 5.3.3 link above fails, check the [MobileRead downgrade thread](https://www.mobileread.com/forums/showthread.php?t=264432) rather than downloading a copy from an unknown site.

Then:

1. Confirm Airplane Mode is still on.
2. Connect the Kindle and open its drive.
3. Look at the USB root (next to `documents`). If any file ending in `.bin` is already there, **stop** and remove or move that file first. Only one update file should be there.
4. Copy `update_kindle_5.3.3.bin` to the USB root, next to `documents`.
5. Wait until the copy finishes. **Do not eject. Do not unplug.** Leave the cable connected for the rest of this part.
6. Wait **at least two minutes** after the copy finishes, so the Kindle can finish writing the file. The [MobileRead downgrade thread](https://www.mobileread.com/forums/showthread.php?t=264432) and the tested install both used this pause. (Some older summaries said to pull the cable out. That is incorrect for this downgrade. Keep the cable connected.)
7. Still leaving the cable connected, **hold the Kindle’s power button until it restarts**, then let go. The exact number of seconds was not timed on the test device; hold until it actually restarts. The MobileRead thread notes that the light may blink as it does so.
8. Leave it connected. Let the firmware installation finish. Do not unplug, do not press buttons during the update, and do not start another update.

When the Kindle has booted again:

9. [Eject it](#how-to-plug-in-the-kindle-and-find-its-drive) and unplug.
10. Open **Settings** → Menu → **Device Info**. The firmware should be **5.3.3**. On the tested Kindle, Device Info showed **5.3.3 (1812030015)**.
11. Check Airplane Mode (or Aeroplane Mode). The test Kindle had turned it **off** after the downgrade. Turn it **back on** before continuing.

**Stop if** Device Info does not show 5.3.3, if the screen shows an error during the update, or if the Kindle does not come back after a reasonable wait. Take a photo of the screen and [ask for help](#where-to-get-help). Do not retry immediately.

---

## Part 4: Install the legacy jailbreak, then the hotfix

Downloads for this part come from NiLuJe’s maintained packages, not from a random mirror.

- Instructions: [Kindle Touch/PW1 jailbreak thread](https://www.mobileread.com/forums/showthread.php?t=186645) and [Kindle Modding’s K5 jailbreak page](https://kindlemodding.org/jailbreaking/Legacy/K5-Jailbreak/).
- Current files: [Snapshots of NiLuJe’s hacks](https://www.mobileread.com/forums/showthread.php?t=225030). Look for **K5 JailBreak (5.0.x - 5.4.4.2)** and, for the next step, **K5 JailBreak Hotfix**. A common package layout is a `.tar.xz` file that contains `kindle-5.4-jailbreak.zip`. Package names can change; use the names the Snapshots thread shows today.
- The [older-device jailbreak index](https://www.mobileread.com/forums/showthread.php?t=320564) is another map of these tools.

<a id="legacy-jailbreak"></a>
### 4a. The jailbreak itself

1. Keep Airplane Mode on.
2. On the computer, download the **K5 JailBreak (5.0.x - 5.4.4.2)** package from the Snapshots thread, and unpack it until `kindle-5.4-jailbreak.zip` is visible.
3. Unzip that zip. Several files will appear. (The tested package had those files copied onto the Kindle; the official pages say to copy **all** of the files from that zip.)
4. Connect the Kindle. Check the USB root for a leftover `update_kindle_5.3.3.bin` or any other `.bin`. If a firmware file is still there, **stop** and move it off the Kindle first.
5. Copy **all** of the files from the unzipped jailbreak folder to the USB root, next to `documents`. Keep every filename exactly as it is. If the computer asks whether to replace an existing `jb.sh`, replace it (that can be a leftover from an unsuccessful newer method).
6. [Eject](#how-to-plug-in-the-kindle-and-find-its-drive) and unplug.
7. On the Kindle, go to Home → Menu → **Settings** → Menu → **Update Your Kindle**.
8. After a few seconds, look for the word **JAILBREAK** at the bottom of the screen.
9. When that has appeared, go to Home → Menu → **Settings** → Menu → **Restart**, as the [Kindle Modding K5 page](https://kindlemodding.org/jailbreaking/Legacy/K5-Jailbreak/) recommends, and wait until Home is back. (The jailbreak may also restart on its own. Either way, wait until Home is back.)

**Stop if** **Update Your Kindle** is greyed out, the screen shows an error, or the JAILBREAK text never appears. Do not send the same update again.

<a id="hotfix"></a>
### 4b. The jailbreak hotfix

The MobileRead thread says to install the **hotfix** so the jailbreak can survive a later firmware update, by placing the hotfix `.bin` at the USB root and using **Update Your Kindle**.

1. From the Snapshots thread, download the **K5 JailBreak Hotfix** and unzip it until the hotfix `.bin` file is visible (the tested filename looked like `Update_jailbreak_hotfix_1.16.N_install.bin`; check the current package).
2. Connect the Kindle. If any other `.bin` is at the root, **stop** and move it off first.
3. Copy the hotfix `.bin` to the USB root, next to `documents`. Not into `mrpackages`.
4. Eject and unplug.
5. Home → Menu → **Settings** → Menu → **Update Your Kindle**. Let it finish.
6. If the Kindle does not restart on its own, use Settings → Menu → **Restart**, then wait for Home.

**Order:** MobileRead’s advice is to have this hotfix in place **before** returning to 5.6.1.1. On the Kindle this guide is based on, the hotfix was installed **after** that return, and the jailbreak still survived. This guide uses the MobileRead order: hotfix first, then Part 5. If the current MobileRead hotfix instructions differ, follow those.

**Stop if** the update option is greyed out or the screen shows an error.

---

<a id="upgrade-5611"></a>
## Part 5: Return to Amazon’s official 5.6.1.1

This update uses the **Update Your Kindle** menu, after ejecting and unplugging. That is different from the downgrade, where the cable stayed connected.

1. Download Amazon’s official 5.6.1.1 file for **Kindle Paperwhite (5th Generation)** from [Amazon’s software updates page](https://www.amazon.com/gp/help/customer/display.html?nodeId=GKMQC26VQQMM8XSW), or the official file [update_kindle_5.6.1.1.bin](https://s3.amazonaws.com/G7G_FirmwareUpdates_WebDownloads/update_kindle_5.6.1.1.bin). Amazon also documents the [manual update steps](https://www.amazon.com/gp/help/customer/display.html?nodeId=T3Gzy1r9vKesyyScWK).
2. If the battery is now low, charge before starting.
3. Keep Airplane Mode on. Connect the Kindle.
4. If another `.bin` is already at the root, **stop** and move it off first. Leave other folders (such as ones created by the jailbreak) alone.
5. Copy `update_kindle_5.6.1.1.bin` to the USB root, next to `documents`.
6. Eject and unplug.
7. Home → Menu → **Settings** → Menu → **Update Your Kindle**.
8. Let it finish. Do not interrupt the installation.
9. Open Settings → Menu → **Device Info** and confirm it shows **5.6.1.1**.
10. Turn Airplane Mode back on if the update turned it off.

**Stop if** Device Info is not 5.6.1.1, or the screen shows an update error.

---

<a id="mrpi-kual"></a>
## Part 6: MRPI, certificates, KUAL, then KOReader

On firmware 5.6.1.1, the tested Kindle needed three helpers before KOReader: **MRPI**, a refreshed **developer certificate** (sometimes called the keystore or MKK), and **KUAL**. Get the current packages from the [Snapshots thread](https://www.mobileread.com/forums/showthread.php?t=225030) and follow [Kindle Modding’s KUAL and MRPI notes](https://kindlemodding.org/jailbreaking/Legacy/post-jailbreak/installing-kual-mrpi/) if that page’s files have changed. Kindles on other firmware may be told to use a newer launcher; this Paperwhite used the classic **KUAL Booklet** installed with MRPI.

Filenames below are what the tested Kindle used. Check the Snapshots thread for today’s names.

### 6a. Copy MRPI onto the Kindle

1. Keep Airplane Mode on.
2. Download the MRPI package for this class of Kindle (the tested notes called it KUAL MRInstaller 1.7.N) and unpack it.
3. Connect the Kindle. Copy the **extensions** folder and the **mrpackages** folder to the USB root, next to `documents`. If `extensions` already exists, merge its contents. **Stop** if the computer offers only to replace the whole folder.
4. Leave the Kindle connected while preparing the next file, or eject if a disconnect is needed; reconnect in the next section.

### 6b. Install the developer certificate with MRPI

On the tested Kindle, typing `;log mrpi` did **not** work until after the hotfix. If nothing happens when that command is searched, stop and go back to the hotfix step rather than repeating it.

1. From the Snapshots thread, get the current developer keystore / MKK installer `.bin` (the tested file was named like `Update_mkk-20250419-k5-ALL_keystore-install.bin`).
2. Connect the Kindle. Put **only** that certificate `.bin` in the **mrpackages** folder. If a KUAL installer is already in `mrpackages`, move it back to the computer for later; do not delete it. The certificate file should be the only `.bin` in `mrpackages` for this step.
3. Eject and unplug.
4. On the Home screen, tap the search icon (the magnifying glass).
5. Type `;log mrpi` exactly, including the semicolon and the space, and submit the search.
6. Let it finish. The tested Kindle restarted on its own. Wait until Home is back.

**Stop if** nothing happens, or the installer reports a failure. Do not repeat the command.

### 6c. Install KUAL with MRPI

1. Get the current **KUAL Booklet** installer from the Snapshots thread (the tested file was `Update_KUALBooklet_v2.7.37_install.bin`). If that package also includes a KUAL hotfix, check the Snapshots thread for whether to install it; that extra package was not clearly confirmed on the test device.
2. Connect the Kindle. Copy the KUAL installer into **mrpackages**. It should be the only `.bin` in that folder. If the certificate installer is still there, move it out first.
3. Eject and unplug.
4. Search `;log mrpi` again, and let it finish.
5. In the library, open the **new** **KUAL** entry. (If an older launcher entry is also present, skip that one. On the test Kindle, the older one could show a signature error.)
6. “No extensions found” is normal if KOReader is not installed yet.

**Stop if** KUAL will not open, or `;log mrpi` does nothing.

<a id="install-koreader"></a>
### 6d. Install KOReader

Follow [KOReader’s Kindle install instructions](https://github.com/koreader/koreader/wiki/Installation-on-Kindle-devices) if anything below disagrees with the current wiki. This Paperwhite uses the method “Manual copying and KUAL” for firmware below 5.16.3.

1. Open the [KOReader Releases](https://github.com/koreader/koreader/releases) page.
2. Download the zip whose name starts with `koreader-kindle-` and ends in `.zip`. **Do not** pick `koreader-kindlehf-` or `koreader-kindlepw2-`. Those are for other Kindles. The original Paperwhite uses the plain **kindle** package. This dashboard was tested with **v2026.07.1**.
3. Unzip it on the computer.
4. Quit anything already running on the Kindle so the Home screen is showing. Connect USB.
5. Copy the **koreader** folder from the zip to the USB root, next to `documents`.
6. Open the zip’s **extensions** folder. Copy the **koreader** folder that is inside it into the Kindle’s existing **extensions** folder. Keep **MRInstaller** as it is. Do not replace the whole `extensions` folder.
7. Nothing for this step goes in `mrpackages`.
8. Eject and unplug.
9. Open the working **KUAL** from the library, then **KOReader**, then **Start KOReader**. Choose ordinary **Start**, not “no framework” or “ASAP.”
10. KOReader should open (often a quickstart guide the first time). That guide can be dismissed.

To leave KOReader later: tap the top of the screen to open its menu, then choose **Exit** (not Restart or Power off). Wait until the normal Kindle library is back before plugging in USB again.

**Stop if** KUAL has no KOReader item, or KOReader will not start. Check that `koreader` is at the USB root and that `extensions` still contains both **MRInstaller** and **koreader**.

---

<a id="install-dashboard"></a>
## Part 7: Install Kindle Dashboard

If `kindledashboard.koplugin` has not been unzipped yet, do that first. See [Downloading files from GitHub](#downloading-files-from-github).

1. Make sure KOReader has fully exited and the Kindle is on its Home or library screen.
2. Connect the Kindle and open its drive.
3. Optional: copy the Kindle’s `documents` folder and its `koreader` folder to the computer as a backup.
4. If an older `koreader/plugins/kindledashboard.koplugin` folder is already there, move it aside after that backup, then copy the new one in.
5. Copy the `kindledashboard.koplugin` folder into `koreader/plugins/`.
6. Confirm this file exists: `koreader/plugins/kindledashboard.koplugin/main.lua`.
7. If this Kindle still has an older copy under the name `centralboard.koplugin`, delete `koreader/plugins/centralboard.koplugin` before starting KOReader again. Leaving both folders loads two copies. The first time Kindle Dashboard opens, it can copy older settings from `koreader/settings/centralboard.lua` into `koreader/settings/kindledashboard.lua` when the new file is not already there.
8. Eject, unplug, and start KOReader: **KUAL** → **KOReader** → **Start KOReader**.
9. Tap the top of the screen to open the KOReader menu.
10. Tap the wrench.
11. Tap **More tools**.
12. Tap **Kindle Dashboard**.

Press and hold **Kindle Dashboard** in that menu to open Settings immediately.

### What the first screen looks like

- A large time, and under it the date.
- A middle band named for the place. The default title is **Minneapolis weather**. With Wi-Fi off it says **No Wi-Fi** and tells you to turn Wi-Fi on and tap that band. It does not invent a temperature.
- A bottom band of stock rows. The starting list is TSLA, RIVN, DJIA, NASDAQ, and S&P 500. Each row says **No data** until a stock feed is chosen and a key is saved.
- **Close** at the bottom. Tap it, or swipe down, to return to the book or file list that was open.

If the Kindle’s year looks impossible, the top of the screen may say **Set device time**. Use **Set date and time** from the clock menu. A clock that is years off can make weather fail a security check.

<a id="settings"></a>
### Settings

1. Turn Wi-Fi back on when ready (in the Kindle settings, or in KOReader: the gear icon, then **Network**).
2. Tap the clock, then **Settings**. Change the place, timezone, and Fahrenheit or Celsius. The starting point is downtown Minneapolis, timezone `America/Chicago`, Fahrenheit, and a 12-hour clock, so the first screen is not blank.
3. Optional: tap **Search for a city** and pick a city.
4. Turn **Open when KOReader starts** on to have the dashboard appear whenever KOReader starts. That shortens a restart after a recharge.
5. Stocks are optional. See the FAQ. To add a free Finnhub key later: clock → **Settings** → **Stocks** → **Feed: Finnhub** → **API key**. After it saves, the button reads **API key: saved**. The key is not shown again. Do not put that key in a public post.

Tap **Close**, or swipe down, to return to reading.

---

<a id="after-the-battery-runs-out"></a>
## After the battery runs out

The dashboard does not come back on its own after the battery dies and is recharged. The Kindle boots to the normal Kindle home or library screen, not KOReader.

1. If the Kindle is stuck on the lock or screensaver screen and the buttons do nothing, hold the power button for about **40 seconds** until the screen flashes and the Kindle restarts.
2. If it only shows an empty-battery or charging screen, leave it charging until it boots. That can take a while after a full drain.
3. Open **KUAL** from the library, then pick **KOReader**.
4. If **Open when KOReader starts** is on, the dashboard opens by itself. If that setting is off, or KOReader opens to a book, go to the file browser, tap the top of the screen, then the wrench, then **More tools**, then **Kindle Dashboard**.

The clock may be wrong until the Kindle gets the time over Wi-Fi. Weather and stocks need Wi-Fi; turn it on and give the dashboard a refresh. Cached stock quotes can show right away. A dead battery normally does not undo the jailbreak; that usually only happens after a firmware update. If **KUAL** is missing, see the hotfix notes in the links above. Do not factory-reset to fix that.

---

<a id="terms"></a>
## Terms

- **Firmware.** The Kindle’s software version, such as 5.6.1.1. It is listed under **Device Info**.
- **Jailbreak.** A one-time process that lets the Kindle run added programs such as KOReader. It is not a new operating system. The usual Kindle bookstore and reading apps stay installed.
- **KOReader.** A free, open-source reading app that runs on a jailbroken Kindle. Kindle Dashboard is a plugin for it, not a standalone Amazon app.
- **KUAL.** Kindle Unified Application Launcher. It appears as a book in the library. Open it to start KOReader.
- **MRPI.** MobileRead Package Installer. It installs certain add-on packages when a short command is typed into the Kindle’s search box.
- **Hotfix.** A follow-up installer that helps the jailbreak survive a later firmware update.
- **USB root.** The top level of the Kindle’s drive when it is plugged into a computer — the same window that already shows a folder named `documents`. “Copy to the root” means put the file **next to** `documents`, not inside it, unless a step says otherwise.
- **Update Your Kindle.** A menu item that installs a `.bin` file copied onto the Kindle. Path on this Paperwhite: Home → Menu → **Settings** → Menu → **Update Your Kindle**.

---

<a id="troubleshooting"></a>
## Troubleshooting

- **The computer cannot see the Kindle.** Use the Home screen (not KOReader), try another cable or port, and allow the computer if asked. Eject before unplugging and try again.
- **Update Your Kindle is greyed out.** A `.bin` may be missing, in the wrong folder, or rejected. Do not keep copying the same file. Check that it is at the USB root (or in `mrpackages` when this guide says so), and that the name was not changed by the browser (remove any `(1)` a browser added). [Ask for help](#where-to-get-help) with a photo.
- **The newer jailbreak method loops on a strange download name.** Stop retrying. Use Part 3 onward.
- **The JAILBREAK text never appears.** Stop. Re-read Part 4 and the [K5 jailbreak page](https://kindlemodding.org/jailbreaking/Legacy/K5-Jailbreak/).
- **`;log mrpi` does nothing.** On the tested Kindle this meant the hotfix was not in place yet, or the command was typed without the semicolon and space. Type it from the Home screen search box. Kindle Modding also suggests a restart if the command does not respond. Do not repeat it repeatedly.
- **Two KUAL icons.** Open the new one. The older launcher can fail with a signature error.
- **Kindle Dashboard is missing from More tools.** The folder must be exactly `koreader/plugins/kindledashboard.koplugin`, with `main.lua` inside it. In KOReader’s last menu icon, under Help, **Disable external plugins and user-patches** has to be off. Restart KOReader after changing that.
- **The screen still shows the Kindle bookstore.** KOReader is not open yet. Start KOReader from KUAL first.
- **Weather says Wi-Fi not connected.** Turn Wi-Fi on, return to the dashboard, and tap the weather title row. The plugin does not turn Wi-Fi on by itself.
- **Weather says DNS failed, Timed out, TLS/certificate error, or HTTP plus a number.** Tap the clock, then **Diagnostics**. **Test connection** is there too. Set the date and time from the clock menu if the year is wrong, then tap the weather title again.
- **Stocks stay on No data.** Choose a feed and save a key. When the market is closed, the heading shows **Closed**, and the dashboard fetches last closing prices once.
- **Stuck on the lock screen after a swipe.** Hold the power button about 40 seconds, then open KUAL and KOReader.
- **After a KOReader update, the dashboard vanished.** Copy the plugin folder back into `koreader/plugins` if the update replaced that folder. Leave `extensions` in place.
- If your Kindle feels slow or laggy, the battery may be worn out. An old battery can sag under load and slow the device down. Replacing it made a noticeable speed difference on our Paperwhite 1.

More plugin cases are in the project’s [install guide](https://github.com/JohnBumstead/kindle-dashboard/blob/main/docs/INSTALL.md).

---

<a id="faq"></a>
## FAQ

**Will I lose my books?**

Usually no. This process is not a factory reset, and the usual Kindle reading apps stay installed. Copy the `documents` folder to the computer before starting. A failed or interrupted firmware update is the main way a Kindle can get into serious trouble, which is why the cable-connected and eject steps matter.

**Can I undo this?**

Kindle Dashboard can be removed by deleting `koreader/plugins/kindledashboard.koplugin` (exit KOReader first). KOReader can be left unused; the normal Kindle software still works. To remove the jailbreak, follow [Kindle Modding’s unjailbreaking page](https://kindlemodding.org/jailbreaking/faq/unjailbreaking.html). Do not start with a factory reset.

**Does it cost anything?**

No. The dashboard, KOReader, and the community jailbreak tools are free. A Finnhub (or Alpaca) key is free if stock prices are wanted, and stocks can be skipped.

**Do I need the stock key?**

No. The clock and weather work without it. Until a key is saved, the stock rows say **No data**.

**Is there an AI assistant in this plugin?**

No. Kindle Dashboard is a clock, weather, battery meter, and optional stocks screen. Any AI reading helper is a separate project and is not installed by these steps.

**Will this work on a newer Kindle?**

The 5.3.3 downgrade is not for newer Kindles. Once KOReader is running, copying the plugin folder is the same idea on other models, but the jailbreak and the KOReader package change by model and firmware. Start with the [wizard](https://kindlemodding.org/jailbreak-wizard.html) and [KOReader’s Kindle page](https://github.com/koreader/koreader/wiki/Installation-on-Kindle-devices). This plugin has been tried on one device: the original Paperwhite, firmware 5.6.1.1, KOReader v2026.07.1.

**Why not use the Kindle Modding wizard for this Paperwhite?**

The [Kindle Modding overview](https://kindlemodding.org/jailbreaking/) and wizard are still the right starting point for checking the model. On this model and firmware, the newer method looped. The downgrade-and-legacy-jailbreak route is what worked on the tested Kindle.

---

<a id="help"></a>
## Where to get help

If a step fails, stop and ask. Include a photo of the Kindle screen. Do not include a serial number, passwords, or API keys.

**Kindle Dashboard questions** (the plugin, settings, weather, stocks, this guide):

1. Open the project’s [Issues](https://github.com/JohnBumstead/kindle-dashboard/issues) page. “Issues” is GitHub’s public question-and-bug list.
2. If GitHub asks for a sign-in, create a free account (Sign up) and return to that page.
3. Click **New issue**.
4. Write a short title, then state what was done, what was expected, and what appeared. Mention that the device is an original 2012 Paperwhite and give the firmware version from **Device Info**. Attach a photo if possible.

**Jailbreak, KUAL, or KOReader questions:**

- [MobileRead Kindle Developer’s Corner](https://www.mobileread.com/forums/forumdisplay.php?f=150), and the threads already linked above.
- [Kindle Modding](https://kindlemodding.org/jailbreaking/), including the [wizard](https://kindlemodding.org/jailbreak-wizard.html). That site also points to its Discord and to the [r/kindlejailbreak](https://www.reddit.com/r/kindlejailbreak/) community.

---

## Official links

- [Kindle Dashboard](https://github.com/JohnBumstead/kindle-dashboard) · [latest release](https://github.com/JohnBumstead/kindle-dashboard/releases/latest) · [install guide](https://github.com/JohnBumstead/kindle-dashboard/blob/main/docs/INSTALL.md)
- [Kindle Modding jailbreak overview](https://kindlemodding.org/jailbreaking/) · [wizard](https://kindlemodding.org/jailbreak-wizard.html) · [K5 jailbreak](https://kindlemodding.org/jailbreaking/Legacy/K5-Jailbreak/) · [KUAL and MRPI](https://kindlemodding.org/jailbreaking/Legacy/post-jailbreak/installing-kual-mrpi/) · [removing a jailbreak](https://kindlemodding.org/jailbreaking/faq/unjailbreaking.html)
- [MobileRead snapshots (downloads)](https://www.mobileread.com/forums/showthread.php?t=225030) · [legacy jailbreak thread](https://www.mobileread.com/forums/showthread.php?t=186645) · [jailbreak index](https://www.mobileread.com/forums/showthread.php?t=320564) · [PW1 5.3.3 downgrade thread](https://www.mobileread.com/forums/showthread.php?t=264432) · [serial number table](https://wiki.mobileread.com/wiki/Kindle_Serial_Numbers)
- [Amazon software updates](https://www.amazon.com/gp/help/customer/display.html?nodeId=GKMQC26VQQMM8XSW) · [manual update steps](https://www.amazon.com/gp/help/customer/display.html?nodeId=T3Gzy1r9vKesyyScWK) · official [5.3.3](https://s3.amazonaws.com/G7G_FirmwareUpdates_WebDownloads/update_kindle_5.3.3.bin) and [5.6.1.1](https://s3.amazonaws.com/G7G_FirmwareUpdates_WebDownloads/update_kindle_5.6.1.1.bin) files
- [KOReader Kindle install](https://github.com/koreader/koreader/wiki/Installation-on-Kindle-devices) · [KOReader releases](https://github.com/koreader/koreader/releases)
- [Finnhub](https://finnhub.io/) (optional, for stock prices)

This is one tested path on one Kindle. If a linked official page disagrees with a filename or a menu in this guide, use the official page and [ask](#where-to-get-help).
