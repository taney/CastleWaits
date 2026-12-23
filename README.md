<p align="center">
  <img src="docs/images/hero.png" alt="CastleWaits for iOS — Disneyland &amp; DCA live wait times" width="100%">
</p>

<h1 align="center">CastleWaits for iOS</h1>

<p align="center">
  <img alt="Version 1.1.0" src="https://img.shields.io/badge/version-1.1.0-5b8cff">
  <img alt="Tests 53/53 passing" src="https://img.shields.io/badge/unit%20tests-53%2F53%20passing-3ddcb0">
  <img alt="Platform iOS 17+" src="https://img.shields.io/badge/platform-iOS%2017%2B-1c274c">
  <img alt="iPhone Duo optimized" src="https://img.shields.io/badge/iPhone%20Duo-native%20layout-8b7cff">
</p>

**CastleWaits** is a fast, native SwiftUI companion for live ride wait times at **Disneyland Park** and **Disney California Adventure**. It puts everything you usually dig for in the official app into one scannable list and an interactive park map: sort by wait time, name, or walking time, group by height requirement across both parks, and see at a glance when a ride is **Down**, **Closed**, or under **Refurbishment**.

- **Bundle ID:** `co.taney.castlewaits`
- **Version:** `1.1.0`
- **Requires:** iOS 17 or later (iPhone and iPad)

---

## ⬇️ Latest build
| | |
|---|---|
| **Release** | [CastleWaits v1.0.2 (build 6)](https://github.com/taney/CastleWaits/releases/tag/v1.0.2-b6) |
| **Direct download** | [CastleWaits-v1.0.2-b6-unsigned.ipa](https://github.com/taney/CastleWaits/releases/download/v1.0.2-b6/CastleWaits-v1.0.2-b6-unsigned.ipa) (unsigned, 953,260 bytes) |
| **Built with** | Xcode 27.1 (build 27A9275), iphoneos27.1 SDK |
| **Unit tests** | 53/53 passing |

---

## ✨ Features

- **Both parks in one list** — switch between **Both Parks**, **Disneyland**, and **DCA**.
- **Sort** by wait time (shortest or longest first), name, nearest / walk time, or status.
- **Live walking times** on every ride row, using precise GPS and a pathway-adjusted walking estimate.
- **Park Map tab** for Disneyland and DCA with live wait-time pins, park filters, Locate Me, and Standard / Hybrid / Imagery styles.
- **Walking navigation** from your current location (or a simulated park pin) with MapKit walking routes, step-by-step guidance, and an Apple Maps handoff.
- **Group by height requirement** across both parks, or by park, status, or no grouping.
- **Rider-height filter** so families only see rides everyone can ride.
- **Ride status badges** for **Operating**, **Down**, **Closed**, and **Refurbishment**.
- **Dual-API freshness** — refreshes [ThemeParks.wiki](https://www.themeparks.wiki/) and [Queue-Times.com](https://queue-times.com/) in parallel, uses the fresher standby wait and status per ride, and shows the last-updated time of both sources in Pacific Time.
- **Ride thumbnails** on each row and detail card, with a persistent in-memory + on-disk cache so scrolling and relaunches stay instant. Settings shows cache size and can clear it; thumbnails can also be turned off.
- **Instant search** by ride or land, and **favorites** pinned to the top.
- **Park hours** for both parks.
- **Single Rider** and **Lightning Lane** details when ThemeParks.wiki provides them.
- **Themes:** Castle Night (default), Fantasyland, Tomorrowland, Haunted Mansion, and Main Street Classic.
- **Native iPhone Duo layout** — full-bleed in all orientations. The unfolded inner screen uses a full-width header and a 2-column ride board; tapping a ride opens a detail sheet.
- **Offline snapshot** bundled for previews and launches without a network connection.

## 🆕 What's new in v1.1.0

- Added a **Map** tab with an interactive Disneyland Resort map, color-coded wait-time pins, ride callouts, park focusing, Locate Me, and map style options.
- Ride rows now show live walking time or off-site distance from your current location, plus a **Nearest / Walk Time** sort.
- Tapping a ride or **Navigate** draws a walking route, ETA, and turn-by-turn guidance, with a compass/pathway fallback when MapKit cannot route an interior walkway.
- Precise When-In-Use location (`kCLLocationAccuracyBest`, and BestForNavigation while guiding) plus a **Simulate Park Location** picker for Main Street Hub, Galaxy's Edge, and Buena Vista Street.
- Attraction pins use ThemeParks.wiki coordinates when available, backed by a bundled entrance table for Disneyland Park and Disney California Adventure.

## What's new in v1.0.3

- Wait times refresh automatically on cold launch and whenever the app returns to the foreground (`scenePhase` becomes `.active`).
- A 12-second debounce skips a second fetch only when a refresh is already running or one finished moments earlier, so launch and the first active scene do not double-fetch.
- Existing rides stay on screen while a refresh is in flight, and the toolbar shows the subtle refreshing spinner.
- ThemeParks.wiki and Queue-Times.com requests send persisted ETags with `If-None-Match`, reuse the cached body on HTTP 304, and still update the displayed fetch time.

## What's new in v1.0.2

- Persistent ride thumbnail cache: decoded images stay in memory (`NSCache`) and on disk under `Caches/RideThumbnails/`, keyed by a SHA-256 of the ride match key.
- Resolved Wikipedia image URLs, including a 7-day negative cache for rides with no photo, persist as JSON so launches skip repeat lookups.
- Thumbnail downloads are capped at 4 in-flight requests, send `CastleWaits/1.0.2 (https://github.com/taney/CastleWaits)`, and are resized to about 320 px before they are stored.
- Settings shows the image-cache count and disk size, with **Clear Image Cache** to fetch fresh thumbnails.

## What's new in v1.0.1

- Full-width iPhone Duo inner-screen layout with a compact header and 2-column ride board.
- Reliable tap-to-open ride details in a sheet, including Lightning Lane, height, and dual-source timestamps.
- Footer and Settings → About read `CFBundleShortVersionString` and `CFBundleVersion` from the app bundle.

## What's new in v1.0.0

- Initial release of CastleWaits for iOS and iPhone Duo.
- Live Disneyland and DCA wait times merged from ThemeParks.wiki API v1 and Queue-Times.com.
- List view with sorting by name, wait time, or status.
- Height-requirement grouping and rider-height filtering across both parks.
- Down / Closed / Refurbishment status badges.
- Ride thumbnails, favorites, search, park hours, and five Disneyland-inspired themes.

## 🌐 Live data

CastleWaits reads public JSON feeds directly from the device:

- `https://api.themeparks.wiki/v1/destinations`
- `https://api.themeparks.wiki/v1/entity/{id}/live`
- `https://api.themeparks.wiki/v1/entity/{id}/children`
- `https://api.themeparks.wiki/v1/entity/{id}/schedule`
- `https://queue-times.com/parks/16/queue_times.json` (Disneyland Park)
- `https://queue-times.com/parks/17/queue_times.json` (Disney California Adventure)

Rides are matched by park and normalized name. The fresher standby wait and open/down status wins; ThemeParks.wiki supplies refurbishment, Single Rider, Lightning Lane, and attraction coordinates when available. CastleWaits also reads `https://api.themeparks.wiki/v1/entity/{id}/children` for live latitude/longitude, then falls back to a bundled entrance-coordinate table. ETag / `If-None-Match` caching keeps refreshes light. Wait times refresh on launch, whenever the app returns to the foreground, and every 5 minutes while the app stays open.

Walking times use a 1.25 m/s pace and a 1.28× pathway factor while you are in or near the resort. MapKit walking directions supply the route polyline and steps when Apple's pedestrian graph can reach the ride entrance.

Ride thumbnails come from a curated Wikipedia / Wikimedia Commons map, loaded through `https://en.wikipedia.org/api/rest_v1/page/summary/<Article_Title>`. Cached thumbnails stay on disk for 30 days so the list remains usable on spotty park Wi-Fi or offline.

---

## 📲 Install (sideloading the unsigned IPA)

The release IPA is **unsigned**, so it must be signed with your own Apple ID or a signing certificate before it will install on a device.

1. Download [`CastleWaits-v1.0.2-b6-unsigned.ipa`](https://github.com/taney/CastleWaits/releases/download/v1.0.2-b6/CastleWaits-v1.0.2-b6-unsigned.ipa) from the [v1.0.2 (build 6) release](https://github.com/taney/CastleWaits/releases/tag/v1.0.2-b6).
2. Sign and install it with one of:
   - **A sideloading tool** such as SideStore, AltStore, or Sideloadly, which re-signs the IPA with your Apple ID.
   - **A signing service** that provides a signing certificate.
   - **Xcode:** install to a connected device from a locally built, signed copy (see [Build from source](#-build-from-source)).
3. On the device, trust the developer profile if prompted (**Settings → General → VPN & Device Management**), then open CastleWaits.
4. Pull to refresh, pick **Both Parks**, **Disneyland**, or **DCA**, and choose your sort and grouping from the filter options.

> Free Apple ID signatures expire after 7 days; refresh the app with your sideloading tool before then.

---

## 🛠 Build from source

Requires macOS with **Xcode 27.1 or newer**. [XcodeGen](https://github.com/yonaskolb/XcodeGen) is optional; `project.yml` can regenerate the Xcode project.

```bash
open CastleWaits.xcodeproj
# or
xcodebuild -project CastleWaits.xcodeproj -scheme CastleWaits \
  -destination 'platform=iOS Simulator,name=iPhone 17' test
```

Build an unsigned device app:

```bash
xcodebuild -project CastleWaits.xcodeproj -scheme CastleWaits -configuration Release \
  -sdk iphoneos -destination 'generic/platform=iOS' \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO
```

Linux / CI logic tests (no Xcode):

```bash
swift test
```

GitHub Actions ([`.github/workflows/ios.yml`](.github/workflows/ios.yml)) selects Xcode 27.1, verifies the iphoneos27.1 SDK, runs the unit tests on an iPhone simulator, builds the unsigned Release app, and publishes a GitHub Release with the unsigned IPA attached.

---

## 📝 Changelog

### v1.1.0 (build 11)
- Interactive Disneyland and DCA park map, live GPS walking times, nearest-ride sorting, and walking navigation with simulated park locations for off-site testing.

### v1.0.3
- Refresh live wait times on launch and every foreground resume, with in-flight deduplication and a 12-second debounce.

### v1.0.2 (build 6)
- Added a two-tier ride thumbnail cache (memory + disk), polite Wikimedia fetching, and Settings cache management.

### v1.0.1 (build 4)
- Replaced the cramped Duo split view with a full-width adaptive ride board, fixed ride selection, unstuck section headers, and dynamic version/build display.

### v1.0.0 (build 2)
- Initial release: dual-API live wait times for Disneyland and DCA, sorting, height-requirement grouping, ride status badges, thumbnails, favorites, search, park hours, and Disneyland-inspired themes.

---

## 🙏 Attribution

**Powered by [ThemeParks.wiki](https://www.themeparks.wiki/) & [Queue-Times.com](https://queue-times.com/).** Ride photos from Wikipedia and Wikimedia Commons.

CastleWaits is an unofficial app and is not affiliated with, endorsed by, or sponsored by The Walt Disney Company. Disneyland, Disney California Adventure, and related names are trademarks of their respective owners.
