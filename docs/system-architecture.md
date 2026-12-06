# Hydration Cat — System Architecture

Native macOS water intake tracker with real-time pose detection via webcam + vision overlay. Detects drinking gestures, sends CloudKit-synced notifications, and displays habit insights.

**Status:** Phase 2 & 3 complete. 15 unit tests.

## Architecture Overview

```
┌─────────────────────────────────────────────────┐
│ AppDelegate + HydrationCatApp (SwiftUI)         │
├─────────────────────────────────────────────────┤
│ MenuBar UI: StatusLabel + PopoverView (window)  │
├─────────────────────────────────────────────────┤
│ DashboardView (tabs: Today, Trends)             │
├─────────────────────────────────────────────────┤
│ Services Layer                                  │
│  ├─ CameraService (AVFoundation)                │
│  ├─ PoseDetectionEngine (Vision API)            │
│  ├─ DrinkClassifier (state machine)             │
│  ├─ PresenceDetector (face tracking)            │
│  ├─ PowerMonitor (battery throttling)           │
│  ├─ ReminderEngine (scheduled notifications)    │
│  ├─ HydrationStore (SwiftData local DB)         │
│  ├─ CloudKitSync (iCloud sync + fallback)       │
│  └─ DataExporter (CSV/JSON export)              │
├─────────────────────────────────────────────────┤
│ Models: DrinkEvent, UserProfile, DailyGoal      │
├─────────────────────────────────────────────────┤
│ Charts: DailyBarChart, WeeklyTrendChart,        │
│         HourlyHeatmap, StreakCard               │
└─────────────────────────────────────────────────┘
```

## Camera Pipeline (Phase 2)

### CameraService
**File:** `Services/Camera/CameraService.swift`

- **Resolution:** 640×480 @ 5fps default
- **Format:** kCVPixelFormatType_32BGRA (AVFoundation)
- **Lifecycle:**
  - `requestPermissionAndStart()` — checks camera permission via CameraPermissionHelper, then starts capture on sessionQueue
  - `pause()` / `resume()` — suspends/resumes capture without deallocating
  - `stop()` — stops + deallocates session
  - `setFPS(fps)` — dynamically adjusts frame rate via device.activeVideoMinFrameDuration

**Key Details:**
- Single-threaded: All AVFoundation work on dedicated `sessionQueue` (GCD, QoS: userInitiated)
- onFrame callback: Passes CVPixelBuffer to PoseDetectionEngine
- Handles permission states: authorized, notDetermined, denied, restricted

### PoseDetectionEngine
**File:** `Services/Vision/PoseDetectionEngine.swift`

Processes frames asynchronously on dedicated queue. Runs two detection modes:

1. **Pose Detection (every frame):**
   - `VNDetectHumanBodyPoseRequest` on each pixel buffer
   - Extracts wrist/nose keypoints → PoseKeypoints struct
   - Fires `onPose` callback to MainActor if valid

2. **Presence Detection (every 150 frames ≈ 30s at 5fps):**
   - `VNDetectFaceRectanglesRequest` sparse interval
   - Reports presence (face detected) → PresenceDetector
   - Allows pausing reminder/camera during absence

**Threading:** Process on `queue` (GCD), callbacks marshalled to MainActor via DispatchQueue.main.

### PoseKeypoints
**File:** `Services/Vision/PoseKeypoints.swift`

Wraps `VNRecognizedPointObservation`, extracts key joints:
- Wrist (left/right), Nose, Elbow, Shoulder, Eye

**Heuristic:** `minWristToNoseRatio` = min(left_wrist_y, right_wrist_y) / nose_y
- `ratio < 0.4` ≈ hand near mouth (drinking gesture)
- Feeds into DrinkClassifier

### DrinkClassifier
**File:** `Services/Vision/DrinkClassifier.swift`

State machine: IDLE → CANDIDATE → COOLDOWN → IDLE

| State | Transition | Trigger |
|-------|-----------|---------|
| **IDLE** | → CANDIDATE | ratio < 0.4 |
| **CANDIDATE** | → COOLDOWN | ratio < 0.4 sustained ≥ 1.5s |
| **COOLDOWN** | → IDLE | 180s elapsed |

When CANDIDATE→COOLDOWN: fires `onDrinkDetected()` callback.

**Thresholds:**
- `ratioThreshold = 0.4`
- `sustainedSeconds = 1.5`
- `cooldownSeconds = 180`

### PresenceDetector
**File:** `Services/Vision/PresenceDetector.swift`

Tracks user presence state: unknown → present ↔ absent

- Input from PoseDetectionEngine presence check
- Notifies ReminderEngine on absence to pause notifications
- State observable for UI display

### PowerMonitor
**File:** `Services/PowerMonitor.swift`

Monitors battery via IOKit, throttles camera FPS:

| Power State | Recommended FPS |
|------------|---|
| AC Powered | 5.0 |
| Battery (>20%) | 5.0 |
| Battery Low (10–20%) | 1.0 |
| Battery Critical (<10%) | 0.0 (pauses) |

**Refresh interval:** 60s check via Timer. Fires `onThrottleChange` callback.

## Data Persistence (Phase 3)

### HydrationStore
**File:** `Services/HydrationStore.swift`

SwiftData-backed store. Models:
- `DrinkEvent` — timestamp, volumeMl (int), source (manual/detected/reminder)
- `UserProfile` — name, dailyGoalMl, streaks
- `DailyGoal` — target ml per day

**Public API:**
- `logDrink(volumeMl, source)` — record event
- `todayTotalMl`, `currentStreak`, `bestStreak` — computed properties
- `allEvents()`, `eventsForDate(_)`, `eventsForHourly()` — queries
- `refresh()` — force reload from disk

### CloudKitSync
**File:** `Services/CloudKitSync.swift`

SwiftData ModelConfiguration with optional CloudKit backing:
- **Container:** `iCloud.com.example.hydrationcat` (private database)
- **Fallback:** Local-only if container not provisioned (e.g., unsigned dev)
- **Config:** `makeConfiguration(schema)` vs `makeLocalConfiguration(schema)`

### DataExporter
**File:** `Services/DataExporter.swift`

Export formats:

- **CSV:** timestamp (ISO8601), volume_ml, source
- **JSON:** Array of {timestamp, volume_ml, source}

File picker via `NSSavePanel` (macOS native).

## UI & Charts (Phase 3)

### DashboardView
**File:** `Views/DashboardView.swift`

Two tabs:

| Tab | Content |
|-----|---------|
| **Today** | Current total, goal progress, drinks list, export buttons |
| **Trends** | StreakCard, DailyBarChart (7d), WeeklyTrendChart (4w), HourlyHeatmap |

**Dimensions:** minWidth 400, minHeight 480

### Charts
- **DailyBarChart:** 7-day intake bars vs goal
- **WeeklyTrendChart:** 4-week rolling totals
- **HourlyHeatmap:** Busiest drinking hours (0–23)
- **StreakCard:** Current + best streaks

## Privacy & Permissions

**Privacy Manifest** (`PrivacyInfo.xcprivacy`):
- Camera (required for pose detection)
- Face API (sparse, ~30s intervals)

**No data leaves device** except CloudKit sync (encrypted, user-controlled).

## Testing

**Test Coverage:** 15 unit tests
- `DrinkClassifierTests` (10): state transitions, threshold edge cases, cooldown/reset, and pose-ratio checks (shoulder width, closer-wrist ratio, keypoint validity)
- `HydrationStoreTests` (5): in-memory SwiftData — add drink, profile/goal, progress clamp, default volume

Both files live in `HydrationCatTests/`. There are no tests for CameraService, PowerMonitor, or CloudKitSync.

## Deployment

**Target:** macOS 14+ (Sonoma+)
**Build:** XCProject with target "HydrationCat"
**Code Signing:** Bundle ID (`com.example.hydrationcat`) and iCloud container are placeholders. Sign with your own team for local runs with camera entitlements; App Store distribution is optional and not set up in this repo

Build clean via Xcode or:
```bash
xcodebuild -scheme HydrationCat -configuration Release
```

Run tests:
```bash
xcodebuild test -scheme HydrationCat
```
