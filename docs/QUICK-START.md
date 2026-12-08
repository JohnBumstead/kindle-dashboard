# Quick start

A clock, weather, and optional stocks screen for an original Kindle Paperwhite (2012), installed as a KOReader plugin. It does not include an AI assistant.

## You need

- An original Kindle Paperwhite (2012), firmware 5.x such as 5.6.1.1. For any other model, use the [Kindle Modding wizard](https://kindlemodding.org/jailbreak-wizard.html).
- A Mac or Windows computer and the Kindle’s USB cable. ([How to connect](BEGINNER-GUIDE.md#connect-usb))
- A charged Kindle. Keep Airplane Mode on during firmware and jailbreak steps.
- Official downloads only (links below). A [Finnhub](https://finnhub.io/) key is optional and only needed for stock prices.

On the Kindle drive, copy files next to the `documents` folder, not inside it, unless a step says otherwise.

## Jailbreak the Kindle

Do not unplug during a firmware update. Stop if **Update Your Kindle** is greyed out or the screen shows an error. If the current Kindle Modding method stops on a download loop, stop retrying and use these steps.

1. Confirm the model and firmware, charge the Kindle, turn on Airplane Mode, and copy the `documents` folder to the computer. ([How](BEGINNER-GUIDE.md#check-model), [backup](BEGINNER-GUIDE.md#charge-and-backup))
2. Copy Amazon’s official [`update_kindle_5.3.3.bin`](https://s3.amazonaws.com/G7G_FirmwareUpdates_WebDownloads/update_kindle_5.3.3.bin) next to `documents`, leave the cable connected, wait two minutes, then hold the power button until it restarts. Confirm **Device Info** shows 5.3.3, and turn Airplane Mode back on if it was turned off. ([How](BEGINNER-GUIDE.md#downgrade-533))
3. Install the legacy jailbreak labeled **FW 5.0.x – 5.4.4.2** from the [Snapshots thread](https://www.mobileread.com/forums/showthread.php?t=225030), then use **Update Your Kindle**. Look for **JAILBREAK**, then Restart. For a plain-English walkthrough of the same jailbreak, see [Kindle Modding’s K5 jailbreak page](https://kindlemodding.org/jailbreaking/Legacy/K5-Jailbreak/). ([How](BEGINNER-GUIDE.md#legacy-jailbreak))
4. Install the [jailbreak hotfix](https://www.mobileread.com/forums/showthread.php?t=225030) the same way. ([How](BEGINNER-GUIDE.md#hotfix))
5. Copy Amazon’s official [`update_kindle_5.6.1.1.bin`](https://s3.amazonaws.com/G7G_FirmwareUpdates_WebDownloads/update_kindle_5.6.1.1.bin) next to `documents`, eject, then use **Update Your Kindle**. Confirm **Device Info** shows 5.6.1.1. ([How](BEGINNER-GUIDE.md#upgrade-5611))
6. Install MRPI, the developer certificate, and KUAL. ([How](BEGINNER-GUIDE.md#mrpi-kual))

## Install KOReader

7. Download the zip named `koreader-kindle-*.zip` (not `kindlehf` or `kindlepw2`) from [KOReader Releases](https://github.com/koreader/koreader/releases). See the [Kindle install page](https://github.com/koreader/koreader/wiki/Installation-on-Kindle-devices).
8. Copy the `koreader` folder to the Kindle drive (next to `documents`), merge its extension into the existing `extensions` folder without replacing that folder, then open **KUAL → KOReader → Start KOReader**. ([How](BEGINNER-GUIDE.md#install-koreader))

## Install the dashboard

9. Download [kindledashboard.koplugin.zip](https://github.com/JohnBumstead/kindle-dashboard/releases/latest/download/kindledashboard.koplugin.zip) from the [latest release](https://github.com/JohnBumstead/kindle-dashboard/releases/latest) (under **Assets**, not the green **Code** button). Unzip it (Mac: double-click; Windows: right-click → Extract All). The folder name must stay `kindledashboard.koplugin`. ([How](BEGINNER-GUIDE.md#download-plugin))
10. Exit KOReader, then copy the `kindledashboard.koplugin` folder into `koreader/plugins/`. Confirm `main.lua` is inside it. ([How](BEGINNER-GUIDE.md#install-dashboard))
11. Eject, start KOReader from KUAL, then open the top menu → wrench → **More tools** → **Kindle Dashboard**.
12. Turn on Wi-Fi and set the place under **Settings** (tap the clock). A stock key is optional. ([Settings](BEGINNER-GUIDE.md#settings))

Stuck? See the [detailed guide](BEGINNER-GUIDE.md) or [open an issue](https://github.com/JohnBumstead/kindle-dashboard/issues).
