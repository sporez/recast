# Recast

Recast is a native iOS app built with SwiftUI and a workspace plus Swift Package layout. The app target stays thin while the package contains the product code, models, services, views, and tests.

## Layout

```text
recast/
├── Config/
├── recast.xcworkspace/
├── Recast.xcodeproj/
├── Recast/
├── RecastPackage/
│   ├── Package.swift
│   ├── Sources/RecastFeature/
│   └── Tests/RecastFeatureTests/
└── RecastUITests/
```

## Development Notes

- Open `recast.xcworkspace` in Xcode.
- The main implementation lives in `RecastPackage/Sources/RecastFeature/`.
- Unit tests live in `RecastPackage/Tests/RecastFeatureTests/`.
- UI tests live in `RecastUITests/`.
- Shared build settings live in `Config/`.

## Configuration

- `Config/Shared.xcconfig` defines the shared app identity and deployment target.
- `Config/Recast.entitlements` contains the app capabilities.
- TMDB credentials are entered in-app and stored locally on device.

## TestFlight

- https://testflight.apple.com/join/tvDzK6Ju
