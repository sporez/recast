# Recast

![Swift](https://img.shields.io/badge/Swift-6.2-orange.svg)
![SwiftUI](https://img.shields.io/badge/SwiftUI-iOS%2026-blue.svg)
![Platform](https://img.shields.io/badge/Platform-iOS-lightgrey.svg)
![License](https://img.shields.io/badge/License-MIT-green.svg)

Recast is a native iOS TMDB client built with SwiftUI, Swift Concurrency, and a workspace plus Swift Package architecture. It's built for looking things up fast: who's in it, where to watch it, and what else they've made, plus discovery, watchlist workflows and custom lists.

## TestFlight

Try the latest public beta on TestFlight:

- https://testflight.apple.com/join/tvDzK6Ju

## Features

- Title pages that put where to watch, cast and key crew first, with full Cast & Crew,
  collections, "More Like This", seasons and episode pages.
- Search across movies, TV and people, with scopes and recent searches.
- Filmographies by role, grouped by year.
- Spoiler controls for character names, episode titles, thumbnails and summaries, with
  tap to reveal.
- Watchlist, favorites and custom TMDB lists: create, rename, delete, sort and filter in
  the Lists tab; long-press any poster to save it.
- Your device's language and region for titles, overviews, release dates and "Now
  Playing".
- Discover trending, popular, top-rated and upcoming lists, in the order you choose.
- Dynamic Type, light and dark mode, and adaptive layouts for iPhone and iPad.

## Tech Stack

- Swift 6.2
- SwiftUI
- Swift Concurrency
- Swift Package Manager
- TMDB v3 and v4 APIs

## Getting Started

### Requirements

- Xcode 26 or later (Swift 6.2)
- iOS 26 or later
- A free TMDB account with an API key or an API read access token (the read access
  token is also needed to create and edit lists)

### Setup

1. Clone the repository.

   ```bash
   git clone https://github.com/sporez/recast.git
   cd recast
   ```

2. Open `recast/recast.xcworkspace` in Xcode.

3. Build the `Recast` scheme on your preferred device or simulator.

4. On first launch, paste your TMDB API key or read access token into the setup screen.
   Get them from [TMDB's API settings](https://www.themoviedb.org/settings/api).

## Project Structure

```text
recast/
├── README.md
├── recast/
│   ├── Config/
│   ├── recast.xcworkspace/
│   ├── Recast.xcodeproj/
│   ├── Recast/
│   ├── RecastPackage/
│   │   ├── Sources/RecastFeature/
│   │   └── Tests/RecastFeatureTests/
│   └── RecastUITests/
```

## Contributing

Pull requests are welcome. For larger changes, open an issue first so the scope is clear.

## License

This project is licensed under the MIT License.

## Acknowledgments

- [The Movie Database (TMDB)](https://www.themoviedb.org/) for the API. This product uses
  the TMDB API but is not endorsed or certified by TMDB.
- [JustWatch](https://www.justwatch.com/) for streaming availability.
