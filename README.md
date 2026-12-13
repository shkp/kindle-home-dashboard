# kindle-home-dashboard

A TRMNL-style e-ink dashboard for a jailbroken **Kindle 4 Non-Touch** (firmware 4.1.x) that runs
entirely on the Kindle: every screen makes one or two small API calls over WiFi and draws the result
itself. No server, no PC.

Screens (cycled with the page-turn buttons, and automatically every 5 minutes):

| Screen | Data | Refresh |
| --- | --- | --- |
| Weather + air quality | [Open-Meteo](https://open-meteo.com) forecast and air-quality APIs (plain HTTP, CSV) | daily |
| Departures | [Transitous](https://transitous.org) public transit API, live times | 15 min |
| Flights overhead | [ADSB.lol](https://adsb.lol) + [adsbdb](https://www.adsbdb.com) route lookup | 15 min |
| Transit map of the day | Metro lines of 30 world cities, pre-drawn from [OpenStreetMap](https://www.openstreetmap.org/copyright) | daily |
| Relief / German sentence | Offline content (optional screens) | daily |

Departure data: [transitous.org/sources](https://transitous.org/sources/). Map data © OpenStreetMap contributors (ODbL).

## How it works

- `extension/` is a [KUAL](https://www.mobileread.com/forums/showthread.php?t=203326) extension. Copy it to
  `/mnt/us/extensions/dashboard` on the Kindle and start it from KUAL: **Dashboard → Start dashboard**.
  It stops the stock UI, rotates the screen to landscape, and runs `bin/dash.sh`. **Home** exits.
- Each screen is `plugins/<name>.sh` defining `render()`, which fetches (cached with a TTL in
  `cache/`), parses with `awk`, and draws with [FBInk](https://github.com/NiLuJe/FBInk) helpers from
  `bin/common.sh` (`txt`, `para`, `rect`, `img`, `footer`, `flush`).
- The Kindle 4's BusyBox (1.7.2) has no `od`/`nohup` and its wget cannot do HTTPS, so three small static
  ARM binaries go in `extension/bin/` (not in this repo, build them yourself):
  - `fbink`: `make legacy` from FBInk with a musl ARM toolchain (`muslcc/x86_64:arm-linux-musleabi`), `LDFLAGS="-Wl,--as-needed -static -no-pie"`
  - `kbd`: `tools/kbd/kbd.c` (waits for a key press with timeout; detaches processes)
  - `curl` + `cacert.pem`: `tools/curl/build.sh` (curl with mbedTLS)
- Fonts go in `extension/fonts/`: Noto Sans Regular/Bold/Italic and Weather Icons (both SIL OFL).
- `tools/gen-transit.mjs` and `tools/gen-assets.mjs` pre-render the map images; `tools/preview/` renders
  approximate screen previews on a PC.

## License

MIT, see `LICENSE`. FBInk (GPL-3.0), curl, mbedTLS and the fonts keep their own licenses.
