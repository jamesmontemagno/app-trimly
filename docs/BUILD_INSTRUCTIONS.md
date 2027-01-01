# Build Instructions for My Weight

## Prerequisites

Before building My Weight, ensure you have:

- A Mac running a version of macOS supported by your Xcode installation
- **Xcode 27.1 or later with the iOS 27.1+ SDK** for full-display iPhone Duo builds, including release archives. The macOS CI job uses Xcode 26.
- Active Apple Developer account (for device deployment)

## Quick Start

### Open in Xcode (Recommended)

1. Clone the repository:
   ```bash
   git clone https://github.com/jamesmontemagno/app-trimly.git
   cd app-trimly
   ```

2. Open the Xcode project or workspace:
   ```bash
   open TrimTally.xcodeproj
   ```
   or double-click `TrimTally.xcodeproj` in Finder.

3. Wait for Xcode to finish indexing and resolving packages.

4. Select your scheme and destination:
   - **iOS**: `TrimTally` scheme with an iOS simulator or connected device
   - **macOS**: `TrimTally` scheme with "My Mac"

5. Build and run: Press `⌘R`.

### Command Line (CI / advanced)

For most development, use Xcode directly. For CI or scripted builds you can use `xcodebuild`:

```bash
git clone https://github.com/jamesmontemagno/app-trimly.git
cd app-trimly

xcodebuild -scheme TrimTally \
           -destination 'generic/platform=iOS Simulator' \
           CODE_SIGNING_ALLOWED=NO build
```

## Project Structure

```
app-trimly/
├── TrimTally.xcodeproj/     # Xcode project + schemes
├── Trimly/                      # Shared iOS + macOS sources
│   ├── TrimlyApp.swift          # App entry point
│   ├── Trimly.swift             # Scene wiring
│   ├── Models/                  # SwiftData models
│   ├── Services/                # DataManager, analytics, integrations
│   ├── Views/                   # SwiftUI screens + Components/
│   ├── Localization/            # L10n helpers + xcstrings
│   ├── Widget/                  # WidgetKit extension
│   ├── Assets.xcassets          # Shared assets
│   └── *.entitlements           # Debug/Release entitlements
├── TrimlyTests/                 # Unit tests
├── TrimlyUITests/               # UI tests
└── docs/                        # Supplemental documentation
```

## Running on Different Platforms

### iOS

1. Open `TrimTally.xcodeproj` in Xcode.
2. Select the `TrimTally` scheme.
3. Choose an iPhone or iPad simulator, or a physical device.
4. Press `⌘R` to build and run.

### iPad window and iPhone Duo checks

The **deployment targets remain iOS 17 and macOS 14**. Linking against the iOS 27.1+ SDK enables edge-to-edge layouts and vertical system bars on Duo; older systems use the local window size and Dynamic Type. Check the active SDK with `xcrun --sdk iphonesimulator --show-sdk-version`. The [iOS CI job](../.github/workflows/macos-tests.yml) checks it and prefers a Duo simulator if available. Unit tests do not exercise the physical hinge.

Use an isolated simulator with sample entries, not personal history. In Device Hub, try closed portrait and landscape, open wide and tall, and partially open book and tabletop. On iPad, rotate and narrow the window from either side. Without relaunching:

- On Today, check the weight, progress and seven-day chart, then reorder or hide cards. In Charts, change range, tap a point with a note and resize. Check scrolling, selection, calendar popovers and recap period.
- In Timeline, narrow a passive preview (stay on the list), then select it, narrow, go Back and reopen the same row. Try a draft note, a filter with no results and hidden measurements. With **Hide weights** on, verify neither values nor notes are visible or spoken in history.
- Fold with the keyboard up in Add/Edit. Check the draft, focus, Save, Cancel and toolbar overflow. Repeat with accessibility text sizes, VoiceOver, Reduce Motion and both appearances.

See [Apple’s resizability checklist](https://developer.apple.com/iphone-duo/prepare/) for device and SDK requirements.

### macOS

1. Open `TrimTally.xcodeproj` in Xcode.
2. Select the `TrimTally` scheme.
3. Choose "My Mac" as the destination.
4. Press `⌘R` to build and run.

## Running Tests

### In Xcode
- Press `⌘U` to run all tests.
- Or use Product → Test from the menu.

### Command Line (CI)
```bash
xcodebuild -scheme TrimTally -destination 'platform=iOS Simulator,name=iPhone Duo' -only-testing:TrimTallyTests test
# Substitute a device listed by xcrun simctl list devices available if needed.
```

## Common Issues

### "No such module SwiftData"
- **Cause**: Trying to build on Linux or non-Apple platform
- **Solution**: Use macOS with Xcode

### "Cannot find 'Model' in scope"
- **Cause**: Xcode version too old
- **Solution**: Select an Xcode installation with the SDK listed in Prerequisites.

### "Unable to resolve package dependencies"
- **Cause**: Network issues or package cache corruption
- **Solution**: 
  ```bash
  rm -rf ~/Library/Developer/Xcode/DerivedData
  ```
  Then reopen project in Xcode

### Signing Issues (iOS Device)
- **Cause**: Missing or invalid provisioning profile
- **Solution**: 
  1. Go to Project Settings → Signing & Capabilities
  2. Select your team
  3. Enable "Automatically manage signing"

## Performance Optimization

For release builds with optimizations:

```bash
swift build -c release
```

In Xcode:
1. Edit Scheme (⌘<)
2. Select "Run"
3. Change Build Configuration to "Release"

## Debugging

### Enable Verbose Logging

Add to your scheme's environment variables:
- `SQLITE_ENABLE_LOGGING` = `1` (for SwiftData/SQLite logging)

### Profiling

Use Instruments for performance analysis:
1. Product → Profile (⌘I)
2. Select instrument (Time Profiler, Allocations, etc.)

## Code Signing

For distribution:

1. **Developer ID Application** (for macOS outside App Store)
2. **iOS Distribution** (for TestFlight/App Store)

Configure in Xcode:
- Target → Signing & Capabilities
- Select appropriate profile

## CI/CD

For automated builds (GitHub Actions, etc.), prefer `xcodebuild`:

```yaml
- name: Build
   run: |
      xcodebuild -scheme TrimTally \
                      -destination 'platform=iOS Simulator,name=iPhone 15 Pro' \
                      clean build
```

## Additional Resources

- [Swift Package Manager Documentation](https://swift.org/package-manager/)
- [SwiftUI Documentation](https://developer.apple.com/documentation/swiftui)
- [SwiftData Documentation](https://developer.apple.com/documentation/swiftdata)
- [Xcode Documentation](https://developer.apple.com/documentation/xcode)

## Support

For build issues:
1. Check existing GitHub Issues
2. Review CONTRIBUTING.md
3. Open a new issue with:
   - macOS version
   - Xcode version
   - Error messages
   - Steps to reproduce
