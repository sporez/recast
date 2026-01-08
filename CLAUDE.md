# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

reCast2 is an iOS app for browsing movies and TV shows using the TMDB (The Movie Database) API. Built with Swift 6.1+ and SwiftUI, targeting iOS 18.0+.

## Build Commands

**IMPORTANT: Always build and test on the physical device (iPhone "Airy"), not the simulator.**

Use XcodeBuildMCP tools (available via MCP server) instead of command-line xcodebuild:

```
# Set session defaults first (run this at the start of each session)
session-set-defaults({
    workspacePath: "/Users/neil/CC/reCast2/reCast2/reCast2.xcworkspace",
    scheme: "reCast2",
    deviceId: "F8621CA4-4F85-50E3-A00F-FE846C848327"  # iPhone "Airy"
})

# Build for device
build_device()

# Get app path and install
get_device_app_path()
install_app_device({ appPath: "PATH_FROM_ABOVE" })

# Launch app
launch_app_device({ bundleId: "com.example.recast2" })

# Run tests on device
test_device()
```

## Project Structure

```
reCast2/
├── reCast2.xcworkspace          # Open this in Xcode
├── reCast2/                     # App shell (minimal - just entry point)
│   └── reCast2App.swift
└── reCast2/reCast2Package/      # ALL development happens here
    └── Sources/reCast2Feature/
        ├── Models/              # Data models (Movie, TVShow, Person, etc.)
        ├── Views/               # SwiftUI views
        │   └── Components/      # Reusable UI components
        ├── ViewModels/          # View-specific logic (being phased out per MV pattern)
        ├── Services/            # TMDBService (API), AuthManager
        └── Utilities/           # TMDBConfig, DateUtils
```

## Architecture

### TMDB API Integration

- **TMDBService** (`Services/TMDBService.swift`): Actor-based API client supporting v3 and v4 endpoints
- **TMDBConfig** (`Utilities/TMDBConfig.swift`): Stores API keys in UserDefaults, provides image URL helpers
- **TMDBEndpoint** (in TMDBService.swift): Enum defining all API endpoints with paths and query items

### Discovery System

The discover page uses a flexible, data-driven architecture:

- **DiscoverListDefinition** (`Models/DiscoverSettings.swift`): Master list of all available TMDB discovery lists (trending, popular, now playing, etc.)
- **DiscoverSettings**: User preferences - which lists are enabled and their order
- **DiscoverViewModel**: Fetches enabled lists in parallel, sorts by user order
- **AnyMediaSection** (`Views/DiscoverView.swift`): Single reusable component for all horizontal list sections

To add a new discovery list: Add entry to `DiscoverListDefinition.allLists` and corresponding endpoint to `TMDBEndpoint`.

### Key Protocols

- **MediaItem** (`Models/Media.swift`): Common interface for Movie, TVShow - enables type-erased collections
- **TMDBResponse<T>**: Generic paginated response wrapper

### Reusable Components

- **PosterCard**: Movie/TV poster with title, rating, subtitle
- **AnyMediaSection**: Horizontal scrolling section with header
- **DetailHeaderView**: Backdrop + poster layout for detail views

## Patterns to Follow

- Use `.task { }` modifier for async work (not Task { } in onAppear)
- All UI code is @MainActor isolated
- TMDBService is an actor for thread-safe API calls
- Settings changes post notifications (e.g., `.discoverSettingsChanged`) for reactive updates
- Movies show release dates as subtitles; TV shows don't

## Configuration

- TMDB API keys are entered by user in Settings and stored in UserDefaults
- Build settings in `Config/*.xcconfig`
- Entitlements in `Config/reCast2.entitlements`

## Detailed Guidelines

See `reCast2/CLAUDE.md` for comprehensive Swift/SwiftUI patterns, concurrency guidelines, and testing practices.
