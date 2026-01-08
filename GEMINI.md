## Gemini Added Memories
- Instructions for Running/Debugging reCast2:

1. **Project Structure**: This is a Workspace (`reCast2.xcworkspace`) with a local Swift Package (`reCast2Feature`). Core logic/views are in `reCast2Package/Sources/reCast2Feature`. Do NOT create duplicate `Sources` in the root; keep only `reCast2App.swift` in the main target which imports `reCast2Feature`.

2. **Signing**: Physical device builds require a Development Team. If CLI signing fails:
   - Ensure `DevelopmentTeam = <TEAM_ID>;` is set in `project.pbxproj` for all targets.
   - If stuck, ask user to open Xcode, select Team in "Signing & Capabilities", and run (`Cmd+R`).

3. **Build Errors**:
   - "Multiple commands produce": Check for duplicate files between root and package. Run `rm -rf Sources` (if redundant) and `clean`.
   - Path retrieval: `DerivedData` paths have random hashes. Use `find ~/Library/Developer/Xcode/DerivedData -name "reCast2.app" -type d` to locate the actual bundle.

4. **Launch & Installation (Physical Device)**:
   - Identify Device: Use `list_devices()` to find the `deviceId` (UDID).
   - Set Defaults: `session-set-defaults(deviceId: "UDID", scheme: "reCast2", workspacePath: "reCast2/reCast2.xcworkspace")`.
   - Build: `build_device(preferXcodebuild: true, extraArgs: ["-allowProvisioningUpdates"])`.
   - Install: `install_app_device(appPath: "...")` (Use path found via `find` if `get_device_app_path` fails).
   - Launch: `launch_app_device(bundleId: "com.neil.reCast2")`.

5. **Quick Xcode MCP Test Workflow**:
   1. `list_devices()` -> Copy UDID.
   2. `session-set-defaults(deviceId: "UDID", scheme: "reCast2", workspacePath: "reCast2/reCast2.xcworkspace")`.
   3. `build_device(preferXcodebuild: true, extraArgs: ["-allowProvisioningUpdates"])`.
   4. `install_app_device(appPath: "/Users/neil/Library/Developer/Xcode/DerivedData/reCast2-.../Build/Products/Debug-iphoneos/reCast2.app")`.
   5. `launch_app_device(bundleId: "com.neil.reCast2")`.

6. **Rating Feature Implementation**:
   - Movie/TV Ratings via TMDB are implemented.
   - Use `RatingSheet` for the UI and `rate(value:)` in detail viewmodels for submissions.
   - Requires authenticated session in `AuthManager`.
