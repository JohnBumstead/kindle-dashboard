# Changelog

## 1.2.0 — 2026-11-28

### Changed

- Stock quotes are now cached in plugin settings, so they show right away when the dashboard opens and survive restarts. When the market is closed, the dashboard fetches once to show the last closing prices, with no repeated polling off-hours, and the stocks heading shows **Closed**. In-session polling is unchanged.

## 1.1.0 — 2026-11-24

### Added

- A phone-style battery meter in the dashboard footer. The footer is now split in a T shape, with **Close** on the left and the battery icon on the right. The icon fills in 8 steps and shows a lightning bolt while charging. The percentage sits beside it in the same font as **Close**, and a **Charge** warning appears below 15% when the Kindle isn't charging.
- The battery level is read on the existing once-a-minute clock update, so the meter adds no extra drain.

## 1.0.1 — 2026-11-18

### Fixed

- Fixed a battery drain of about 9% an hour while the dashboard was open. The dashboard kept the Kindle awake in a way KOReader didn't know about, so KOReader's auto-suspend got stuck in a busy loop (see [koreader/koreader#16194](https://github.com/koreader/koreader/issues/16194)). The dashboard now sets KOReader's own keep-alive flag while it's open, the same way the built-in Keep alive plugin does. An overnight test showed about 1.5% an hour.
- The dashboard no longer pokes the Kindle power manager every minute.
- It logs a warning when a clock update runs 5 or more minutes late.

### Docs

- Added community jailbreak resources, and a short account of what one original Paperwhite needed before this plugin. This is not a jailbreak procedure.

## 1.0.0 — 2026-11-10

First public release. This is the build running on an original Kindle Paperwhite (firmware 5.6.1.1, KOReader v2026.07.1).

- Full-screen clock and date that update every minute
- While the dashboard is open, idle sleep is held off so the clock can keep ticking; after standby, the clock paints the current minute as soon as the Kindle wakes
- US National Weather Service conditions and hourly forecast for a place you choose, with Open-Meteo as the fallback
- A stock and ETF list you can edit. Prices come from a Finnhub API key you supply. Alpaca is optional
- Settings, reached by tapping the clock: city search, coordinates, timezone, Fahrenheit or Celsius, 12-hour or 24-hour time, weather refresh, frontlight, API key, and open when KOReader starts
