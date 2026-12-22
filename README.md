# moi-datetime

Gregorian and Jalali calendar arithmetic, English and Persian formatting and bundled IANA time zones for moi.

**0.4.0** for moi 2.0.0-beta.1 · [API reference](https://moi-meta.github.io/moi/v2.0.0-beta.1/#moi-datetime@0.4.0) · [Registry](https://moi-meta.github.io/moi-registry/?package=moi-datetime@0.4.0) · [For moi 1.1](https://github.com/moi-meta/moi-datetime/tree/v0.3.0)

Use Gregorian and Jalali dates with IANA time zones in [moi](https://github.com/moi-meta/moi) 2.0.0-beta.1. Install with `moi add moi-datetime@0.4.0`. The library is MIT licensed.

```scheme
(import
  moi-datetime:dt
  moi-datetime/zones:zones)

(def tehran (zones/open "Asia/Tehran"))
(def day (dt/local-date tehran 1710892800 :jalali))
(display (dt/format-date day :fa :long))
```

This prints **۱ فروردین ۱۴۰۳**. Save exact POSIX seconds for instants. Save a calendar, day and IANA zone name for recurring local deadlines.

## Calendar arithmetic

- `(dt/date :gregorian 2024 3 20)` and `(dt/date :jalali 1403 1 1)` denote the same day. Use `convert` to change calendars. Gregorian years 1–9999 and Jalali years 1278–1479 are supported. The Jalali interval stays inside [Borkowski's documented 33-year cycle](https://www.astro.uni.torun.pl/~kb/Papers/EMP/PersianC-EMP.htm). Future civil calendars may change. The tests include Nowruz fixtures, leap-day boundaries and a round trip through every supported Jalali day.
- `add-days` and `add-months` take a date and a signed count. Months clamp to the last available day. Adding a local day can mean 23 or 25 elapsed hours. Add seconds to an instant when measuring elapsed time.
- `format-date` accepts `:en`, `:en-US`, `:fa` and `:fa-IR`, with optional `:numeric` (year first) or `:long`. Locale selects the month names and digits. Calendar selection is explicit. No OS locale settings are changed.

## Time zones

Use `dt/utc`, `(dt/fixed-offset 12600)` or a zone loaded once with `zones/open`. Named zones accept UTC instants from 1900-01-01 inclusive through 2101-01-01 exclusive. `dt/local-time` returns a list of three integers. `(dt/to-instant zone day 1 30 0)` refuses missing or repeated local times. On a repeated time add `:earlier` or `:later` as the last argument. Skipped times always raise. A second must be 0–59. Leap seconds are excluded.

The bundled data comes from the public-domain [IANA time-zone database](https://www.iana.org/time-zones), 2026f, Ubuntu 24.04 rearguard, POSIX with backzone. Historical coverage depends on the source. Future offsets are predictions from this revision. No network request or host zone lookup occurs in an app. For headless tests, read `assets/zones.bin` with `get-bytevector-all` and call `(dt/zone bytes "America/New_York")`.

## Refresh the database

Review the release and local tzdata configuration, update `zone-version` in the library, then run these commands from the package on a Linux host with matching tzdata and glibc. The generator rejects a different release. Recheck transition fixtures, publish a new package version and update application pins to distribute new rules.

```sh
mkdir -p out
export LC_ALL=C
src=/usr/share/zoneinfo/tzdata.zi
head -1 "$src" > out/transitions
awk '/^Z / {print $2} /^L / {print $3}' "$src" |sort -u | xargs zdump -i -c 1900,2101 >> out/transitions
wc -l out/transitions;grep -c ^TZ out/transitions
scheme --libdirs src --script tools/build-zones.ss out/transitions assets/zones.bin
```

## Build and test

From this checkout beside the moi SDK, run the host suite with threaded Chez 10.4.1.

```sh
scheme --libdirs "src:../moi/scheme" --script tests/check.ss
```

On Windows use `;` between paths. From the SDK run `moi test --suite package-probe --source ../moi-datetime` to build a fresh ZIP and run the release fixture on the desktop. Add `--target x86_64 --serial emulator-5584` to run it on a disposable Android emulator. See the [package guide](https://github.com/moi-meta/moi/blob/main/docs/plugins.md).

## Public API

Select a call for its parameters, return value, examples and source. For local help use `moi api list moi-datetime`.

### `moi-datetime`

`(import moi-datetime:datetime)`

| Call | Purpose |
| --- | --- |
| [`(datetime/add-days date days)`](https://moi-meta.github.io/moi/v2.0.0-beta.1/#moi-datetime@0.4.0/add-days) | Move by whole calendar days. This is separate from elapsed seconds across a clock change. |
| [`(datetime/add-months date months)`](https://moi-meta.github.io/moi/v2.0.0-beta.1/#moi-datetime@0.4.0/add-months) | Move by calendar months and clamp the day to the last valid day of the result. |
| [`(datetime/convert date calendar)`](https://moi-meta.github.io/moi/v2.0.0-beta.1/#moi-datetime@0.4.0/convert) | Convert between Gregorian and Jalali calendars without changing the day. Rejects out-of-range years. |
| [`(datetime/date calendar year month day)`](https://moi-meta.github.io/moi/v2.0.0-beta.1/#moi-datetime@0.4.0/date) | Validate a Gregorian date (years 1–9999) or Jalali date (1278–1479). |
| [`(datetime/date-calendar date)`](https://moi-meta.github.io/moi/v2.0.0-beta.1/#moi-datetime@0.4.0/date-calendar) | Read the calendar of a civil date. |
| [`(datetime/date-day date)`](https://moi-meta.github.io/moi/v2.0.0-beta.1/#moi-datetime@0.4.0/date-day) | Read the day of a civil date. |
| [`(datetime/date-month date)`](https://moi-meta.github.io/moi/v2.0.0-beta.1/#moi-datetime@0.4.0/date-month) | Read the month of a civil date. |
| [`(datetime/date-year date)`](https://moi-meta.github.io/moi/v2.0.0-beta.1/#moi-datetime@0.4.0/date-year) | Read the year of a civil date. |
| [`(datetime/date? value)`](https://moi-meta.github.io/moi/v2.0.0-beta.1/#moi-datetime@0.4.0/date%3F) | Recognize a civil date created by this package. |
| [`(datetime/days-in-month calendar year month)`](https://moi-meta.github.io/moi/v2.0.0-beta.1/#moi-datetime@0.4.0/days-in-month) | Count the days of a one-based month, including any leap day. |
| [`(datetime/fixed-offset seconds)`](https://moi-meta.github.io/moi/v2.0.0-beta.1/#moi-datetime@0.4.0/fixed-offset) | Make a fixed zone east of UTC in seconds. Absolute value must be less than one day. |
| [`(datetime/format-date date locale)`<br>`(datetime/format-date date locale style)`](https://moi-meta.github.io/moi/v2.0.0-beta.1/#moi-datetime@0.4.0/format-date) | Render a date in its own calendar using en, en-US, fa or fa-IR. Styles are numeric (default) or long. |
| [`(datetime/leap-year? calendar year)`](https://moi-meta.github.io/moi/v2.0.0-beta.1/#moi-datetime@0.4.0/leap-year%3F) | Check whether the chosen calendar has 366 days for this year. |
| [`(datetime/local-date zone instant calendar)`](https://moi-meta.github.io/moi/v2.0.0-beta.1/#moi-datetime@0.4.0/local-date) | Find the local date at exact POSIX seconds. Calendar is gregorian or jalali. |
| [`(datetime/local-time zone instant)`](https://moi-meta.github.io/moi/v2.0.0-beta.1/#moi-datetime@0.4.0/local-time) | Find the wall clock at exact POSIX seconds. |
| [`(datetime/offset-at zone instant)`](https://moi-meta.github.io/moi/v2.0.0-beta.1/#moi-datetime@0.4.0/offset-at) | Find the UTC offset at exact integer POSIX seconds. |
| [`(datetime/to-instant zone date hour minute second)`<br>`(datetime/to-instant zone date hour minute second overlap)`](https://moi-meta.github.io/moi/v2.0.0-beta.1/#moi-datetime@0.4.0/to-instant) | Resolve a local time. A skipped time always raises. For repeated times select earlier or later explicitly, or reject by default. |
| [`datetime/utc`](https://moi-meta.github.io/moi/v2.0.0-beta.1/#moi-datetime@0.4.0/utc) | Use the fixed zero offset when converting POSIX seconds. |
| [`(datetime/zone bytes name)`](https://moi-meta.github.io/moi/v2.0.0-beta.1/#moi-datetime@0.4.0/zone) | Look up a case-sensitive IANA name in the matching binary database. For bundled rules use moi-datetime/zones. |
| [`datetime/zone-version`](https://moi-meta.github.io/moi/v2.0.0-beta.1/#moi-datetime@0.4.0/zone-version) | Check the IANA data release used by this package. |

### `moi-datetime/zones`

`(import moi-datetime/zones:zones)`

| Call | Purpose |
| --- | --- |
| [`(zones/open name)`](https://moi-meta.github.io/moi/v2.0.0-beta.1/#moi-datetime@0.4.0/zones/open) | Load a named IANA zone from the bundled asset. Reuse this value when converting many instants. |
