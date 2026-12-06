# Developer Guide — Hydration Cat

Quick reference for common development tasks.

## Setup

### Prerequisites
- **macOS:** 14+ (Sonoma+)
- **Xcode:** 16.0+ (required for Swift 6)
- **Swift:** 6 (project.yml sets `SWIFT_VERSION: "6.0"`)

### Clone & Build
```bash
git clone https://github.com/johngalt26/hydration-cat-app.git
cd hydration-cat-app
xcodebuild -scheme HydrationCat -configuration Debug
```

### First Run
1. Open `HydrationCat.xcodeproj` in Xcode
2. Select target "HydrationCat"
3. Run (⌘R) — camera permission prompt appears on first launch
4. Grant camera access in System Settings > Privacy & Security > Camera

## Architecture Quick Start

**Three core layers:**

| Layer | Files | Role |
|-------|-------|------|
| **Services** | `Services/*` | Camera, vision, persistence, power monitoring |
| **Models** | `Models/*` | SwiftData entities (DrinkEvent, UserProfile) |
| **Views** | `Views/*` | SwiftUI UI (Dashboard, charts, popover) |

**Signal flow:**
```
Camera (5fps) 
  → CameraService (AVFoundation capture)
  → PoseDetectionEngine (Vision keypoints)
  → DrinkClassifier (state machine)
  → onDrinkDetected callback
  → HydrationStore.logDrink()
  → DashboardView re-renders
```

## Common Tasks

### 1. Adjust Drink Detection Threshold

**File:** `Services/Vision/DrinkClassifier.swift`

```swift
static let ratioThreshold: CGFloat = 0.4  // ← Lower = more sensitive
static let sustainedSeconds: TimeInterval = 1.5  // ← Duration to confirm
static let cooldownSeconds: TimeInterval = 180.0  // ← Prevent duplicates
```

**Test:** Run `DrinkClassifierTests` after changing.

### 2. Change Camera FPS

**Default:** 5fps (good balance of accuracy + power)

**Option A:** Battery-aware throttling
```swift
// Services/PowerMonitor.swift
var recommendedFPS: Double {
    switch powerState {
    case .batteryCritical: return 0.0  // ← Change here
    case .batteryLow:      return 1.0  // ← Or here
    default:               return 5.0  // ← Or here
    }
}
```

**Option B:** Manual override
```swift
camera.setFPS(2.0)  // Force 2fps
```

### 3. Add a New Chart

**Example:** Monthly trend view

1. Create `Views/Charts/MonthlyTrendChart.swift`:
```swift
import SwiftUI
import Charts

struct MonthlyTrendChart: View {
    let monthlyTotals: [(month: Date, total: Int)]
    
    var body: some View {
        Chart {
            ForEach(monthlyTotals, id: \.month) { data in
                LineMark(
                    x: .value("Month", data.month, unit: .month),
                    y: .value("Total ml", data.total)
                )
            }
        }
        .frame(height: 300)
    }
}
```

2. Update `DashboardView.swift`:
```swift
private var monthlyData: [(month: Date, total: Int)] = []

private var trendsTab: some View {
    ScrollView {
        VStack {
            // ... existing charts ...
            chartSection("Monthly Trend") {
                MonthlyTrendChart(monthlyTotals: monthlyData)
            }
        }
    }
}

private func reloadChartData() {
    // ... existing data loading ...
    monthlyData = store.monthlyTotals()  // Add this
}
```

3. Add method to `HydrationStore`:
```swift
func monthlyTotals() -> [(month: Date, total: Int)] {
    // Group events by month, sum volumes
}
```

### 4. Export to a New Format

**File:** `Services/DataExporter.swift`

Add method:
```swift
func exportXML() -> String {
    let events = store.allEvents()
    var xml = "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n<events>\n"
    for e in events {
        xml += "  <event timestamp=\"\(e.timestamp)\" volume=\"\(e.volumeMl)\" source=\"\(e.sourceRaw)\"/>\n"
    }
    xml += "</events>"
    return xml
}

func presentXMLSavePanel() {
    presentSavePanel(content: exportXML(), suggestedName: "hydration-export.xml", ext: "xml")
}
```

Update `DashboardView` to add button:
```swift
private var exportButtons: some View {
    HStack(spacing: 8) {
        Button("Export CSV") { exporter?.presentCSVSavePanel() }
        Button("Export JSON") { exporter?.presentJSONSavePanel() }
        Button("Export XML") { exporter?.presentXMLSavePanel() }  // ← New
    }
}
```

### 5. Add a New Reminder Type

**File:** `Services/ReminderEngine.swift`

Current: Sends notification at fixed times.

To add "smart reminders" (based on intake patterns):

```swift
enum ReminderTrigger {
    case fixedTime(hour: Int, minute: Int)
    case intakeFall(thresholdMl: Int)  // ← New: trigger if hourly intake < threshold
}

func scheduleReminder(_ trigger: ReminderTrigger) {
    switch trigger {
    case .fixedTime(let h, let m):
        // Existing logic
        
    case .intakeFall(let threshold):
        // Check last hour intake, schedule if below threshold
        let hourlyTotal = store.eventsThisHour().reduce(0) { $0 + $1.volumeMl }
        if hourlyTotal < threshold {
            sendNotification(title: "Time to hydrate!", subtitle: "You're behind today")
        }
    }
}
```

### 6. Debug Pose Detection

**Approach 1:** Print keypoints to console
```swift
// In PoseDetectionEngine.swift, after creating PoseKeypoints:
let kp = PoseKeypoints(observation: obs)
print("Wrist: (\(kp.leftWrist?.x ?? 0), \(kp.leftWrist?.y ?? 0))")
print("Nose: (\(kp.nose?.x ?? 0), \(kp.nose?.y ?? 0))")
print("Ratio: \(kp.minWristToNoseRatio ?? -1)")
```

**Approach 2:** Add visualization overlay (advanced)
Create `CameraDebugOverlay` that draws keypoints on screen.

### 7. Test a Feature Locally

```bash
# Run all tests
xcodebuild test -scheme HydrationCat

# Run specific test class
xcodebuild test -scheme HydrationCat -only DrinkClassifierTests

# Run specific test case
xcodebuild test -scheme HydrationCat -only DrinkClassifierTests/testIDLEToCandidateTransition
```

### 8. Check Performance

**Tool:** Xcode Instruments

1. Xcode → Product → Profile (⌘I)
2. Select "System Trace" or "Energy Impact"
3. Start recording, use app for 30s
4. Stop, analyze metrics:
   - CPU: Should be <10% idle
   - Memory: Should stay <150MB
   - Energy: Should be <2 mW idle

### 9. Handle Camera Permission Denied

**File:** `Views/PermissionDeniedView.swift`

Shows when state = .denied. Direct user to System Settings:
```swift
Button("Enable in Settings") {
    NSWorkspace.shared.open(
        URL(fileURLWithPath: "/System/Library/PreferencePanes/Security.prefPane")
    )
}
```

### 10. CloudKit Debug

**Option A:** Local-only mode (no iCloud)
```swift
// In HydrationCatApp.swift, change:
let config = CloudKitSync.makeConfiguration(schema: schema)
// To:
let config = CloudKitSync.makeLocalConfiguration(schema: schema)
```

**Option B:** Check CloudKit logs
```bash
log stream --predicate 'eventMessage contains "CloudKit"' --level debug
```

## Testing Checklist

Before committing:

- [ ] `xcodebuild test` passes (15 unit tests)
- [ ] No compiler warnings
- [ ] Camera permission works (first run + deny + re-allow)
- [ ] Drink detection triggers on test video
- [ ] CloudKit syncs with test iCloud account (or gracefully falls back)
- [ ] Battery throttling changes FPS in Power Saver mode
- [ ] Export generates valid CSV/JSON (open in Excel or Python)
- [ ] Dashboard charts update in real-time as you log drinks

## File Reference

| File | Purpose | Key Functions |
|------|---------|---------------|
| `HydrationCatApp.swift` | Entry point, SwiftData setup | `@main` app definition |
| `App/AppDelegate.swift` | Menu bar icon + window lifecycle | `statusBar` setup |
| `Models/DrinkEvent.swift` | Hydration event model | `@Model` with SwiftData |
| `Services/Camera/CameraService.swift` | Webcam capture | `requestPermissionAndStart()`, `setFPS()` |
| `Services/Vision/PoseDetectionEngine.swift` | Vision keypoint detection | `process(pixelBuffer:)` |
| `Services/Vision/DrinkClassifier.swift` | Drink gesture recognition | `evaluate(keypoints:)` |
| `Services/PowerMonitor.swift` | Battery throttling | `recommendedFPS`, `onThrottleChange` |
| `Services/HydrationStore.swift` | Data persistence | `logDrink()`, `todayTotalMl` |
| `Services/CloudKitSync.swift` | iCloud config | `makeConfiguration()` |
| `Views/DashboardView.swift` | Main UI | Today + Trends tabs |
| `Views/Charts/DailyBarChart.swift` | 7-day chart | SwiftUI Chart wrapper |

## Useful Commands

```bash
# Clean build
xcodebuild clean -scheme HydrationCat

# Build for release
xcodebuild -scheme HydrationCat -configuration Release

# Run with verbose logging
xcodebuild -scheme HydrationCat -verbose 2>&1 | grep -i error

# Find all TODO comments
grep -r "TODO\|FIXME" HydrationCat/

# Check Swift syntax
swift -parse HydrationCat/**/*.swift

# Open Xcode
open HydrationCat.xcodeproj
```

## Common Issues

### Issue: Camera permission denied
**Fix:** System Settings > Privacy & Security > Camera → grant HydrationCat

### Issue: Build fails "Vision not found"
**Fix:** Ensure target's Build Phases includes Vision framework

### Issue: CloudKit sync doesn't work
**Fix:** Check iCloud account is signed in (System Preferences) + container ID matches signing provisioning profile

### Issue: Pose detection misses gestures in low light
**Fix:** Increase `DrinkClassifier.sustainedSeconds` to allow more tolerance, or increase brightness of environment

### Issue: False drink detections (arm raised non-drinking)
**Fix:** Lower `ratioThreshold` to 0.35, or increase `sustainedSeconds` to 2.0

## Optional App Store distribution

If you submit your own build to the App Store:

- [ ] Increment build number in Xcode
- [ ] Update version string in Info.plist
- [ ] Write release notes
- [ ] Take fresh screenshots (3–5 screenshots, show key features)
- [ ] Fill in privacy policy URL
- [ ] Code sign with production certificate
- [ ] Run final test build on clean macOS machine
- [ ] Submit to App Review via App Store Connect

## Questions?

Refer to:
- **Architecture:** See `docs/system-architecture.md`
- **Requirements:** See `docs/project-overview-pdr.md`
- **Code Style:** See `docs/code-standards.md`
- **Full Codebase Map:** See `docs/codebase-summary.md`
