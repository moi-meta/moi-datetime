# moi-datetime

Use [moi-datetime 0.2.0](https://github.com/moi-meta/moi-datetime/tree/v0.2.0) with [moi 0.85](https://github.com/moi-meta/moi/blob/v0.85.0/docs/sdk-upgrades.md). The catalog also admits 1.0.0-rc.1, 1.0.0-rc.2 and stable 1.0.x. For an older SDK, keep [0.1.0](https://github.com/moi-meta/moi-datetime/tree/v0.1.0) and its original pins.

Use Gregorian and Jalali dates with IANA time zones in [moi](https://github.com/moi-meta/moi) 0.85.0 to 1.0.x. Install with `moi add moi-datetime@0.2.0`. The library is MIT licensed.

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
