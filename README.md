# CastleWaits

Unofficial, fast wait-times companion for **Disneyland Park** and **Disney California Adventure**. Built as a cleaner alternative to the official Disneyland app: one scannable list, sort by wait or name, group by height requirement across both parks, and clear Down / Closed / Refurbishment status.

- Bundle ID: `co.taney.castlewaits`
- Version: **1.0.0 (1)**
- UI: native SwiftUI, optimized for iPhone Duo (full-bleed, all orientations, size-class adaptive split view)

## Live data

CastleWaits refreshes **ThemeParks.wiki API v1** and **Queue-Times.com** in parallel:

- `https://api.themeparks.wiki/v1/destinations`
- `https://api.themeparks.wiki/v1/entity/{id}/live`
- `https://api.themeparks.wiki/v1/entity/{id}/schedule`
- `https://queue-times.com/parks/16/queue_times.json` (Disneyland Park)
- `https://queue-times.com/parks/17/queue_times.json` (Disney California Adventure)

Rides are matched by park + normalized name. The fresher standby wait and open/down status wins. ThemeParks.wiki still supplies `REFURBISHMENT`, Single Rider, and Lightning Lane when those fields exist. ETag / `If-None-Match` caching is used, auto-refresh is 5 minutes, and a labeled offline snapshot is bundled for previews and no-network launches.

Ride thumbnails come from a curated Wikipedia / Wikimedia Commons map, refreshed on demand through `https://en.wikipedia.org/api/rest_v1/page/summary/<Article_Title>` and cached in memory and on disk.

## Features

- Both Parks / Disneyland / DCA filters
- Sort by wait (shortest or longest), name, or status
- Group by height requirement, park, status, or none
- Rider-height filter for families
- Instant search by ride or land
- Favorites pinned to the top
- Park hours and dual-source last-updated times in Pacific Time
- Themes: Castle Night (default), Fantasyland, Tomorrowland, Haunted Mansion, Main Street Classic
- Settings toggle for ride thumbnails

## Attribution

Powered by ThemeParks.wiki & Queue-Times.com. Ride photos from Wikipedia and Wikimedia Commons. CastleWaits is not affiliated with The Walt Disney Company.

## Build

Requires **Xcode 27.1 or 27.2**.

```bash
open CastleWaits.xcodeproj
# or
xcodebuild -project CastleWaits.xcodeproj -scheme CastleWaits -destination 'platform=iOS Simulator,name=iPhone 17'
```

Linux / CI logic tests (no Xcode):

```bash
swift test
```

`project.yml` is included for XcodeGen if you prefer to regenerate the Xcode project.
