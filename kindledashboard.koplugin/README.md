# Kindle Dashboard

This folder is the KOReader plugin. It turns the Kindle screen into a full-screen clock, weather report, and stock list.

## Install

1. Quit KOReader so the Kindle is on its home screen, then connect the Kindle to your computer with the USB cable.
2. Copy this whole folder into `koreader/plugins/` on the Kindle. The folder name has to stay `kindledashboard.koplugin`.
3. Check that `koreader/plugins/kindledashboard.koplugin/main.lua` is there.
4. Eject the Kindle, unplug it, and start KOReader.
5. Tap the top of the screen, then the wrench, then **More tools**, then **Kindle Dashboard**.

You need a jailbroken Kindle that already runs [KOReader](https://github.com/koreader/koreader). This folder does not jailbreak a Kindle and does not install KOReader. KOReader's own install page is here: <https://github.com/koreader/koreader/wiki/Installation-on-Kindle-devices>.

## Stocks

Each stock row says **No data** until you add a key of your own. Tap the clock at the top of the dashboard, then **Settings**, then **Stocks**. Choose **Feed: Finnhub**, tap **API key**, and paste a free key from <https://finnhub.io/register>. Alpaca is optional. The key is saved on the Kindle. It is not stored in this folder.

## Full guide

Install steps, settings, and troubleshooting: <https://github.com/JohnBumstead/kindle-dashboard/blob/main/docs/INSTALL.md>

Made by John Bumstead. [MIT License](https://github.com/JohnBumstead/kindle-dashboard/blob/main/LICENSE).
