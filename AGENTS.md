# AGENTS.md

Guide for agentic coding in this repository. Read before making changes.

## Quick Context
- Repo: reCast2 iOS app (Swift 6.1+, SwiftUI, iOS 18+).
- Architecture: workspace + Swift Package; app shell is minimal.
- Primary code lives in `reCast2/reCast2Package/Sources/reCast2Feature/`.
- Tests: Swift Testing in `reCast2/reCast2Package/Tests/reCast2FeatureTests/`.
- UI tests: `reCast2/reCast2UITests/` with `reCast2/reCast2.xctestplan`.

## AI Rules Files
- `CLAUDE.md` and `reCast2/CLAUDE.md` are authoritative rules.
- No Cursor rules (`.cursor/rules/` or `.cursorrules`) found.
- No Copilot rules (`.github/copilot-instructions.md`) found.

## Build / Run / Test (XcodeBuildMCP tools)
Always use XcodeBuildMCP tools (not raw `xcodebuild`).
IMPORTANT: build and test on the physical device iPhone "Airy" only. No simulator or host-based test runs.

### Set session defaults (run once per session)
```javascript
session-set-defaults({
    workspacePath: "/Users/neil/CC/reCast2/reCast2/reCast2.xcworkspace",
    scheme: "reCast2",
    deviceId: "F8621CA4-4F85-50E3-A00F-FE846C848327"
})
```

### Build + install + launch (device)
```javascript
build_device()
get_device_app_path()
install_app_device({ appPath: "PATH_FROM_ABOVE" })
launch_app_device({ bundleId: "com.example.recast2" })
```

### Run all tests (device)
```javascript
test_device()
```

### Run a single test (device)
Use `-only-testing` with the Xcode test target.
```javascript
test_device({
    extraArgs: ["-only-testing:reCast2FeatureTests/SomeSuite/testName"]
})
```

### Linting
- No dedicated lint/format tooling is configured.
- Use Xcode/Swift compiler warnings as the lint signal.
- Avoid introducing SwiftFormat/SwiftLint unless explicitly requested.

## Code Style Guidelines

### Imports
- Keep imports minimal; remove unused imports.
- `import SwiftUI` first in UI files; add `Foundation` only when needed.
- Avoid broad, unused framework imports.

### Formatting
- Use standard Swift formatting (4-space indentation).
- One blank line between major declarations.
- Keep line lengths readable; wrap long parameter lists.
- Prefer `// MARK:` to separate logical sections in large files.

### Naming
- Types/Protocols: `UpperCamelCase`.
- Functions/variables: `lowerCamelCase`.
- Boolean names use `is`, `has`, `can` prefixes.
- Views end with `View`, services end with `Service`.
- Avoid abbreviations unless they are common domain terms (TMDB, API).

### Types and Data
- Prefer `struct` for models; use `class` only for reference semantics.
- Use `enum` with associated values for state and API variants.
- When crossing concurrency boundaries, ensure `Sendable` conformance.
- Use `final` for classes unless subclassing is required.

### SwiftUI Architecture (MV Pattern)
- No ViewModels for new features; favor pure SwiftUI state.
- Use `@State`, `@Binding`, `@Environment`, `@Observable`, `@Bindable`.
- Views are state renderers; put business logic in services/clients.
- Split large views into small, focused subviews.
- Use `.task {}` for async work tied to view lifecycle.
- Avoid `Task {}` in `onAppear` (no auto-cancel).

### Concurrency
- Use Swift Concurrency (async/await) only; no GCD.
- All UI work is `@MainActor` isolated.
- Use actors for network, cache, and other shared mutable state.
- Mark concurrent closures as `@Sendable` when required.
- Respect cancellation and avoid detached tasks without need.

### Error Handling
- Prefer early returns and `guard` for validation failures.
- Avoid force unwraps; handle optionals explicitly.
- Use typed errors (`enum` + `LocalizedError`) for user-facing messages.
- No empty `catch` blocks; log or surface failures meaningfully.

### Testing
- Use Swift Testing (`import Testing`, `@Test`, `#expect`, `#require`).
- Tests live in `reCast2/reCast2Package/Tests/reCast2FeatureTests/`.
- One test file per source file when practical.
- Add tests for bug fixes and edge cases.

### Accessibility & UI
- Provide accessibility labels for interactive controls.
- Use `accessibilityIdentifier` for UI testing.
- Respect Dynamic Type; avoid hard-coded font sizes when possible.

### Security & Privacy
- Never log secrets or API keys.
- Use HTTPS for all network calls.
- Prefer Keychain for credentials and UserDefaults for settings.

## Repo-Specific Notes
- All feature work belongs in `reCast2/reCast2Package/Sources/reCast2Feature/`.
- `reCast2/` target is a thin app shell; keep it minimal.
- If a type is used by the app target, mark it `public` (including `init`).
- TMDB configuration lives in `Utilities/TMDBConfig.swift`.
- TMDB API client is the `TMDBService` actor in `Services/TMDBService.swift`.
- Discover lists are defined in `Models/DiscoverSettings.swift`.

## Suggested Workflow
1. Edit/extend code in the SPM package.
2. Run `test_device()` for device validation.
3. Build/install/launch on Airy for manual QA.
