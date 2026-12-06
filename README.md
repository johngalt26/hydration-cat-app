# Hydration Cat

A native macOS menu bar app that tracks your water intake automatically. It uses the Vision framework to recognize a drinking gesture (wrist-to-mouth) from the webcam, logs it, and sends reminders that pause when you are away from the desk. Everything runs on-device; no images are stored or sent anywhere.

## Features

- **Automatic drink detection** from the built-in webcam via on-device pose detection (low frame rate, throttled on battery)
- **Smart reminders** that pause when you are not present
- **Analytics dashboard**: daily goal progress, 7-day bars, weekly trend, hourly heatmap, streaks
- **CSV / JSON export** through the native file picker
- **Optional iCloud (CloudKit) sync** with a local-only fallback
- **Menu bar popover** with an animated cat

## Stack

Swift 6, SwiftUI, SwiftData, Vision, AVFoundation, Swift Charts, CloudKit, XcodeGen. Unit tests with XCTest.

## Run

Requires macOS 14+ and Xcode 16+.

```bash
git clone https://github.com/johngalt26/hydration-cat-app.git
cd hydration-cat-app
open HydrationCat.xcodeproj
```

Pick your own signing team under *Signing & Capabilities*, then press Run. The bundle identifier is `com.example.hydrationcat`; change it (and the iCloud container in `HydrationCat/HydrationCat.entitlements` and `HydrationCat/Services/CloudKitSync.swift`) to your own if you want CloudKit sync. To regenerate the Xcode project from `project.yml`, run `xcodegen generate`.

Tests: `xcodebuild test -scheme HydrationCat`.

## Docs

See [docs/](docs/README.md) for the architecture, code standards and developer guide.

## License

MIT, see [LICENSE](LICENSE).
