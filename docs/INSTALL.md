# Install Kindle Dashboard

This guide is for someone who has a Kindle and wants the clock, weather, and stocks screen. If the Kindle is not jailbroken, or KOReader is not installed yet, start with the next section. The plugin steps after that are a folder copy. They do not assume you have installed a plugin before.

Kindle Dashboard is a KOReader plugin.

For an original Paperwhite (2012) that is not set up yet, start with the [quick start](QUICK-START.md).

## Before you start: jailbreak your Kindle and install KOReader

This plugin needs a jailbroken Kindle running KOReader. Jailbreak routes depend on your exact model and firmware. Follow the community guides for your own device. The links below are places to go. They are not a procedure written for this plugin.

- [Kindle Modding jailbreak overview](https://kindlemodding.org/jailbreaking/)
- [Kindle Modding jailbreak wizard](https://kindlemodding.org/jailbreak-wizard.html), which asks which Kindle you have
- [KUAL and MRPI notes for legacy jailbreaks](https://kindlemodding.org/jailbreaking/Legacy/post-jailbreak/installing-kual-mrpi/)
- [MobileRead Kindle Developer's Corner](https://www.mobileread.com/forums/forumdisplay.php?f=150)
- [MobileRead older-device jailbreak thread](https://www.mobileread.com/forums/showthread.php?t=320564)
- [MobileRead Snapshots of NiLuJe's hacks](https://www.mobileread.com/forums/showthread.php?t=225030), where the legacy jailbreak and hotfix files are
- [MobileRead Kindle serial number table](https://wiki.mobileread.com/wiki/Kindle_Serial_Numbers), to identify your model
- [KOReader's Kindle install instructions](https://github.com/koreader/koreader/wiki/Installation-on-Kindle-devices)

### What it took on my Kindle

This is one device's experience, and it is not the route for every Kindle. For an original Paperwhite, see the [Quick Start](QUICK-START.md). For any other Kindle, follow Kindle Modding.

Mine is an original Kindle Paperwhite (2012, PW1, Wi-Fi). It started on firmware 5.6.1.1 and was not jailbroken. The newer Kindle Modding jailbreak method got stuck in a loop on this PW1 at 5.6.1.1. That is a known payload problem on that model.

What worked on this Kindle was a downgrade to firmware 5.3.3 with Amazon's official 5.3.3 update, the legacy NiLuJe jailbreak labeled "FW 5.0.x - 5.4.4.2" from the [MobileRead Snapshots thread](https://www.mobileread.com/forums/showthread.php?t=225030), the jailbreak hotfix so the jailbreak would survive an update, and Amazon's official update back to 5.6.1.1. After that, the Kindle had MRPI, KUAL, and an updated developer keystore. KOReader v2026.07.1 came next, and then this plugin.

Firmware and jailbreak routes vary by model and version, so for any other Kindle, follow Kindle Modding and MobileRead.

## What you need

- A jailbroken Kindle with [KOReader](https://github.com/koreader/koreader) already installed. Where to read about that is in [Before you start](#before-you-start-jailbreak-your-kindle-and-install-koreader), including [KOReader's Kindle install page](https://github.com/koreader/koreader/wiki/Installation-on-Kindle-devices). Use the KOReader package that page names for your model. Official downloads are listed at <https://github.com/koreader/koreader/releases>.
- A computer and the Kindle's USB cable.
- Wi-Fi on the Kindle when you want weather or stock prices.
- A free Finnhub API key if you want prices. You can skip that and still use the clock and the weather.

The screen in the project photo was taken on an original Kindle Paperwhite (2012), firmware 5.6.1.1, KOReader v2026.07.1. That is the only device this plugin has been tried on. Once KOReader is running, the copy steps below are the same on any Kindle. The KOReader package itself can differ by model, and KOReader's wiki is the list to trust for that package.

On the Kindle, open Settings and write down the model name and the firmware version before you pick a KOReader download. "Paperwhite" covers several different devices.

## Before you copy anything

- Charge the Kindle. Do not start a USB copy on a nearly empty battery.
- Quit KOReader completely so the Kindle is on its normal home screen. Plugging in while KOReader is still running can interrupt the copy. KOReader says this on its Kindle install page.
- On the computer, copy the Kindle's `documents` folder and its `koreader` folder somewhere safe. That backup is your books, KOReader settings, and plugins. It is not a firmware backup.

The Kindle's USB disk also has an `extensions` folder, used by some launchers. Leave `extensions` where it is. You are adding one folder inside `koreader/plugins`.

## Download the plugin

1. Open the latest release: <https://github.com/JohnBumstead/kindle-dashboard/releases/latest>
2. Under **Assets**, download **kindledashboard.koplugin.zip**. Direct link: <https://github.com/JohnBumstead/kindle-dashboard/releases/latest/download/kindledashboard.koplugin.zip>
3. Unzip that file on the computer. You should see a folder named `kindledashboard.koplugin`, and inside it a file named `main.lua`.

Use that release zip. The green **Code** button on the repository page downloads the whole project, including this guide and the photo. That archive also works, but the plugin is the inner folder named `kindledashboard.koplugin`, and that is the folder to copy.

The folder name has to stay exactly `kindledashboard.koplugin`.

## Copy it onto the Kindle

1. Quit KOReader and wait until the Kindle home screen is back.
2. Connect the USB cable. If the Kindle asks, allow the computer.
3. Open the Kindle disk. On a Mac it is often named Kindle. On Windows it appears under This PC. If the disk has another name, use that name.
4. If an older `koreader/plugins/kindledashboard.koplugin` is already there, move it aside after you have the backup above, then copy the new one in.
5. Copy the new `kindledashboard.koplugin` folder into `koreader/plugins/`.
6. Check that this file exists: `koreader/plugins/kindledashboard.koplugin/main.lua`.
7. Eject the Kindle, unplug it, and start KOReader the same way you already do.

## Open the dashboard

1. Tap the top of the screen to open the KOReader menu.
2. Tap the wrench.
3. Tap **More tools**.
4. Tap **Kindle Dashboard**.

Press and hold **Kindle Dashboard** in that menu if you want Settings immediately.

### What the first screen looks like

- A large time, and under it the date.
- A middle band named for the place. The default title is **Minneapolis weather**. With Wi-Fi off it says **No Wi-Fi** and tells you to turn Wi-Fi on and tap that band.
- With Wi-Fi on, after a short wait, a condition, a temperature, an observation time, and a row of later hours. Hours after midnight carry the next day's name. If the observation is more than 20 minutes old, the line says **delayed**. A forecast that came from Open-Meteo is labeled **Open-Meteo**.
- A bottom band. The starting list is TSLA, RIVN, DJIA, NASDAQ, and S&P 500. Each row says **No data** until you choose a stock feed and save a key. After that, TSLA and RIVN show a share price, and the three index rows show the percent change of a fund that tracks the index (DIA, ONEQ, and SPY). The fund's dollar price is not shown on those index rows.
- **Close** at the bottom. Tap it, or swipe down. You return to the book or the file list you were in. The clock timer and any weather request stop.

If the Kindle's year looks impossible, the top of the screen says **Set device time** instead of a normal clock. Use **Set date and time** from the clock menu below. Certificate checks stay on, and a clock that is years off can make those checks fail.

Tap **Close** when you want to go back to reading. To leave KOReader entirely, use KOReader's own exit and return to the Kindle home screen before you plug in USB again.

## After the battery runs out (restarting the dashboard)

The dashboard does not come back on its own after the Kindle's battery dies and you recharge it. The Kindle boots to the stock home or library screen, not KOReader. KOReader does not start at boot unless you have added a separate autostart add-on.

1. Open **KUAL** (it appears as a book in the Kindle library), then pick **KOReader**.
2. If **Open when KOReader starts** is on, the dashboard opens by itself once KOReader starts. That setting is in **Settings**, behind a tap on the clock.
3. If the setting is off, or KOReader opens to a book, go to the file browser, tap the top of the screen, then the wrench, then **More tools**, then **Kindle Dashboard**.

Turn **Open when KOReader starts** on if you want a restart to be just **KUAL**, then **KOReader**.

A few things to check after a full drain:

- A fully drained Kindle may show only an empty-battery or charging screen at first. Leave it charging a while (roughly 15 to 30 minutes is a rule of thumb) before it boots.
- The clock may be wrong until the Kindle gets the time over Wi-Fi. Turn Wi-Fi on in the Kindle settings or in KOReader (the gear icon, then **Network**).
- Weather and stocks need Wi-Fi. If they show no data, turn Wi-Fi on and give the dashboard one refresh cycle. Cached stock quotes show right away.
- The jailbreak normally survives a battery drain. If **KUAL** is missing or will not open, the jailbreak's hotfix likely needs re-running. See [Before you start](#before-you-start-jailbreak-your-kindle-and-install-koreader) for those resources. The hotfix usually only needs re-running after a firmware update, not after a recharge.
- Anything KOReader had to tear down at shutdown, such as its SSH server, stays off after a restart until you turn it on again.

## Settings, place, timezone, and the clock

Tap the clock. The menu offers:

- **Set date and time**
- **Settings**
- **Clock details**
- **Diagnostics**
- **Test connection**

Settings starts at Minneapolis, 44.9778, -93.2650, timezone `America/Chicago`, Fahrenheit, and a 12-hour clock. That's just a starting point so the first screen isn't blank. Change it to your own location.

- **Rename place** changes the title on the weather band.
- **Enter coordinates** takes latitude and longitude separated by a comma. The weather cache is dropped and a new request can start.
- **Search for a city** asks Open-Meteo's geocoding service for up to five matches, with region and country, and you pick one. If two cities share a name, you will see both. This search does not supply the forecast. Open-Meteo geocoding is offered for non-commercial use under CC BY 4.0; see <https://open-meteo.com/en/terms> and <https://open-meteo.com/en/licence>. If the timezone name that comes back is not in the list below, the place is still saved and the clock zone is left as it was.
- **Time zone** picks the zone used to draw the clock and the forecast hours. It does not change the Kindle's own timezone setting. Opening the list does not change the clock.
- Fahrenheit or Celsius, and 12-hour or 24-hour, apply to this dashboard only.
- **Weather refresh** cycles through 10, 15, 30, and 60 minutes. 15 is the default.
- **Light on open** is **off** or **keep**. Off is the default: the frontlight turns off when the dashboard opens. Keep leaves the light where it was.
- **Tap light** is 30 seconds, 60 seconds, or 2 minutes. 60 seconds is the default. A tap on the lower part of the screen turns the saved level back on for that long, then the light goes off again. Another tap starts the time over.
- **Open when KOReader starts** is off by default. Turn it on if you want the dashboard to open by itself each time KOReader starts.
- **Stocks** is the feed, the API key, and the watchlist. See below.

Zones included, with their current daylight-saving rules where those rules exist:

- `UTC`
- `America/New_York`
- `America/Chicago`
- `America/Denver`
- `America/Phoenix` (no daylight saving)
- `America/Los_Angeles`
- `America/Anchorage`
- `Pacific/Honolulu` (no daylight saving)
- `America/Puerto_Rico` (no daylight saving)
- `Europe/London`
- `Europe/Paris`
- `Asia/Tokyo` (no daylight saving)

Zones whose daylight-saving period crosses New Year, including Australian eastern time, are not in this list. An old Kindle may not have a full timezone database. This list is calculated inside the plugin so it does not depend on the Kindle's zone files.

### Set the clock from the dashboard

1. Tap the clock, then **Set date and time**.
2. Enter the date in the timezone you selected. This step does not change the clock.
3. Enter the time in that same timezone.
4. Read the confirmation. It states the local time and the UTC instant. If that local time falls in the missing hour when clocks spring forward, the plugin refuses and explains the gap. If that hour happens twice when clocks fall back, it asks which one you mean.
5. Tap **Set clock** only if the confirmation is the instant you want. **Don't change** leaves the clock alone.

The plugin then asks KOReader to set that instant, and it reads the clock back. It tells you if the device did not accept the change or if the read-back does not match. It does not turn on Wi-Fi, and it does not sync time from the network. The clock on the dashboard is the Kindle's own clock, converted into the zone you picked.

### The clock and standby

The time updates once a minute. While the dashboard is open, the plugin asks KOReader to hold off idle sleep, and it holds off the screensaver, so that minute timer can keep running. Closing the dashboard restores the previous sleep behavior.

The cover and the power button can still suspend the Kindle. This plugin does not wake a sleeping Kindle, and it does not set a wake alarm. KOReader's timer pauses during standby while the Kindle's clock keeps going. When the Kindle wakes, the dashboard reads the current time and paints that minute, instead of waiting out a timer that was frozen during sleep.

### Frontlight

When the dashboard opens, it reads the current frontlight level through KOReader and turns the light off, unless **Light on open** is set to **keep**. That uses KOReader's frontlight calls. Close puts the original level back, including leaving it off if it was already off.

Tap the lower part of the screen, including the stock list, to turn that saved level on for the tap-light time. If the saved level was 0, the tap uses a mid-range level, and Close still returns the light to off. The clock tap opens the menu and also lights the screen so the menu can be read. The weather retry target is the title and current-conditions row, so a tap there tries the forecast again. Taps elsewhere do not start a new weather request.

Wi-Fi, and leaving the Kindle awake while the dashboard is open, cost more battery than the frontlight. Turning the light off does not put the Kindle to sleep.

## Weather

For a place the US National Weather Service covers, the dashboard asks `api.weather.gov` for the grid that belongs to the coordinates, then for the latest observation and the hourly forecast. The plugin does not ship a guessed grid. The request uses HTTPS. Certificate verification stays on, using KOReader's `data/ca-bundle.crt` when that file is present. There is no account and no key.

The hourly strip shows hours the forecast included that have not already ended. Temperatures on that strip are forecast temperatures. The large temperature is the observation when one was returned. Observations are often late. More than 20 minutes is labeled **delayed**.

If the National Weather Service cannot be reached, or the place is outside its coverage, the dashboard tries Open-Meteo for the same coordinates and labels that forecast **Open-Meteo**. Certificate checks stay on for that request too. Open-Meteo's free forecast API is non-commercial; see <https://open-meteo.com/en/terms>. If both fail, the band names the failure: **Wi-Fi not connected**, **DNS failed**, **Timed out**, **TLS/certificate error**, or **HTTP 403** (and the same pattern for other HTTP statuses). No temperature is invented.

Tap the weather title and current-conditions row to try again. The rest of that band does not start a request. The dashboard does not turn Wi-Fi on by itself and does not keep retrying in a loop. A successful reading is asked for again on the interval saved in Settings. The clock updates on its own minute and does not wait for weather. Close cancels the weather job.

**Test connection**, in the clock menu, requests `https://example.com/` and `https://api.weather.gov/` with the same certificate checks. Each line says HTTP 200 or the error class. That separates a general connection problem from a problem with the weather service alone.

**Diagnostics** shows the last error text, the address that was requested, the time, and a short note of memory use and how many timers are pending. The same events are appended to `koreader/kindledashboard.log` on the Kindle. Quit KOReader, connect USB, and open that file on the computer if you want it. The file is kept to about 48 KB. Your API key is not written there.

## Stocks and a free Finnhub key

The default list is **TSLA**, **RIVN**, then three index rows. Those rows are not the index level. Each one follows a fund that tracks the index, and the large number is that fund's **percent change**:

- **DJIA**, small note **via DIA**
- **NASDAQ**, small note **via ONEQ** (ONEQ tracks the Nasdaq Composite, not the Nasdaq-100)
- **S&P 500**, small note **via SPY**

The fund's dollar price is not shown on those rows, so it cannot be mistaken for the Dow, Nasdaq, or S&P level. TSLA and RIVN show a share price when a feed returns one. Until you choose a feed, every value stays **No data**.

The screen fits several rows (up to eight symbols can be saved). To change the feed or type a key: tap the clock, tap **Settings**, tap **Stocks**. **Feed: None**, **Feed: Finnhub**, and **Feed: Alpaca** are on that screen. The one in use is marked **on**. Then tap **API key**. The box starts empty. After you save, the button reads **API key: saved** and the key is not shown again. Alpaca asks for the key id and then the secret. Both have to be saved.

**Watchlist** on that same Stocks screen can add, remove, and reorder symbols. The same list is in `koreader/settings/kindledashboard.lua` under `symbols`, as ticker symbols (`DIA`, not `DJIA`). The default index rows are mapped to funds (for example, SPY for S&P 500), but an index name you type in yourself is not. A name such as `S&P 500` or `^GSPC` is kept on the list and stays **No data**. It is not sent to a quote service. There is no free source in this plugin for the index level itself.

### Create the Finnhub key

1. Open <https://finnhub.io/register> and create a free account.
2. Sign in and copy the API key from the Finnhub dashboard.
3. On the Kindle: clock, **Settings**, **Stocks**, **Feed: Finnhub**, **API key**. Paste the key and save.

Treat that key like a password. It lives only in `koreader/settings/kindledashboard.lua` on the Kindle. Do not send that settings file to anyone, and do not put it in a public place. This repository's defaults ship with an empty key.

During the session, quotes are requested on weekdays from 8:30 a.m. through 3:00 p.m. Central Time (9:30 a.m. through 4:00 p.m. Eastern), about every 15 minutes. NYSE full-day holidays count as closed: New Year's Day, Martin Luther King Jr. Day, Presidents Day, Good Friday, Memorial Day, Juneteenth, Independence Day, Labor Day, Thanksgiving, and Christmas. A holiday that falls on a Saturday is observed the Friday before, and one that falls on a Sunday is observed the Monday after, except that New Year's Day on a Saturday is not observed on the Friday. The dates are worked out by rule, so there is no list to update each year. On early-close days (July 3, the day after Thanksgiving, and December 24, when they are trading days) the session ends at 12:00 p.m. Central (1:00 p.m. Eastern). When the market is closed, including weekends and holidays, the dashboard fetches once to show the last closing prices and does not keep polling, and the stocks heading shows **Closed**. Last quotes are cached in plugin settings so they show as soon as the dashboard opens and survive restarts. The time used is the Kindle's clock. Each quote can show the time of that print.

Two feeds are built in. You supply your own key. Certificate checks stay on.

- **Finnhub.** One request per symbol to `https://finnhub.io/api/v1/quote`. Finnhub describes that endpoint as real-time US stock quotes. The free plan allows about 60 calls a minute. For DIA, ONEQ, and SPY the dashboard uses the percent field, not the fund price.
- **Alpaca** (optional). One request for the whole list to `https://data.alpaca.markets/v2/stocks/snapshots` with `feed=iex`. Alpaca's Basic plan includes latest US stock and ETF data from IEX. A row from that feed is labeled **IEX**. The percent on an index row is the IEX trade compared with the previous daily close, not an index level. Create a key at <https://alpaca.markets/> if you want this feed. You do not need Alpaca if Finnhub is enough.

## Remove the plugin

1. Quit KOReader and return to the Kindle home screen.
2. Connect USB.
3. Delete `koreader/plugins/kindledashboard.koplugin`.
4. Optional: delete `koreader/settings/kindledashboard.lua` if you also want the saved place, watchlist, and API key gone.
5. Eject, then start KOReader.

You can instead hide it without deleting the folder: wrench, **More tools**, **Plugin management**, **User plugins**, uncheck Kindle Dashboard, and let KOReader restart.

## If something looks wrong

- The menu item is missing. Confirm the folder is exactly `koreader/plugins/kindledashboard.koplugin` and that `main.lua` is inside it. In the KOReader menu's last icon, under Help, **Disable external plugins and user-patches** must be off. Restart KOReader after changing that.
- The screen still shows the Kindle bookstore. You are not inside KOReader. Open KOReader first.
- The dashboard did not come back after charging. The Kindle boots to its home screen, not KOReader. See [After the battery runs out](#after-the-battery-runs-out-restarting-the-dashboard).
- Close does not return you to your book. Swipe down on the dashboard. If the dashboard was not open, you are in normal KOReader and should use KOReader's own exit.
- Weather says **Wi-Fi not connected**. Turn Wi-Fi on from the Kindle or from KOReader's network menu, come back to the dashboard, and tap the weather title row.
- Weather says **DNS failed**, **Timed out**, **TLS/certificate error**, or **HTTP** plus a number. Tap the clock, then **Diagnostics**, and read the full line. **Test connection** tells you whether example.com fails the same way. After you quit KOReader and connect USB, the notes are also in `koreader/kindledashboard.log`. Certificate checks are not turned off. A clock that is years off can cause a TLS error. Set the clock from the dashboard, then tap the weather title row again.
- The forecast line says **Open-Meteo**. The National Weather Service request failed or does not cover that place, and the numbers are from Open-Meteo. The label is there so the source is not mistaken for the Weather Service.
- Stocks stay on **No data**. Open **Settings**, then **Stocks**, choose Finnhub or Alpaca, and save a key. When the market is closed, the dashboard fetches once for the last closing prices, and the heading shows **Closed**.
- The time is right on the dashboard but the Kindle home screen is different. The dashboard draws its own zone. It does not rewrite the Kindle's timezone name.
- The clock seems late after the Kindle has been asleep. Open the dashboard, or wake the Kindle if it is already open. The minute is painted from the current time on wake. If it still looks stuck, quit KOReader, connect USB, and read `koreader/kindledashboard.log`.
- After a KOReader update, copy the plugin folder back into `koreader/plugins` if the update replaced that folder. Leave `extensions` in place.

## Limits

- Tried on the original Kindle Paperwhite, firmware 5.6.1.1, with KOReader v2026.07.1. It has not been tried on other Kindles.
- The plugin does not wake a sleeping Kindle. Sleep, the cover, and the power button can still suspend the device.
- Wi-Fi and staying awake while the dashboard is open use more battery than the frontlight.
