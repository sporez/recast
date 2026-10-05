# Recast

![Swift](https://img.shields.io/badge/Swift-6.1-orange.svg)
![SwiftUI](https://img.shields.io/badge/SwiftUI-iOS%2018.4-blue.svg)
![Platform](https://img.shields.io/badge/Platform-iOS-lightgrey.svg)
![License](https://img.shields.io/badge/License-MIT-green.svg)

Recast is a native iOS TMDB client built with SwiftUI, Swift Concurrency, and a workspace plus Swift Package architecture. It focuses on fast discovery, rich detail views, watchlist workflows, and custom list management.

## TestFlight

Try the latest public beta on TestFlight:

- https://testflight.apple.com/join/tvDzK6Ju

## Features

- Discover trending, popular, top-rated, and upcoming movies and shows.
- Search for movies, TV series, and people.
- Browse cast, seasons, episodes, watch providers, videos, and ratings.
- Manage favorites, watchlists, and custom TMDB lists.
- Use a modern SwiftUI interface tuned for iPhone and iPad.

## Tech Stack

- Swift 6.1+
- SwiftUI
- Swift Concurrency
- Swift Package Manager
- TMDB v3 and v4 APIs

## Getting Started

### Requirements

- Xcode 16.3 or later (Swift 6.1)
- iOS 18.4 or later
- A TMDB account with a v3 API key and v4 access token

### Setup

1. Clone the repository.

   ```bash
   git clone https://github.com/sporez/recast.git
   cd recast
   ```

2. Open `recast/recast.xcworkspace` in Xcode.

3. Build the `Recast` scheme on your preferred device or simulator.

4. Enter your TMDB credentials in the app's account settings after launch.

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

- [The Movie Database (TMDB)](https://www.themoviedb.org/) for the API.
