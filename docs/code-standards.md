# Code Standards & Codebase Structure

## Codebase Organization

```
HydrationCat/
├── HydrationCatApp.swift              # Entry point, AppDelegate setup
├── App/
│   ├── AppState.swift                 # Global app state (Observable)
│   └── AppDelegate.swift               # Menu bar + lifecycle
├── Models/
│   ├── DrinkEvent.swift                # @Model: timestamp, volumeMl, source
│   ├── UserProfile.swift               # @Model: name, dailyGoalMl, streaks
│   └── DailyGoal.swift                 # @Model: target ml/day
├── Services/
│   ├── Camera/
│   │   ├── CameraService.swift         # AVFoundation capture
│   │   └── CameraPermissionHelper.swift # Permission requests
│   ├── Vision/
│   │   ├── PoseDetectionEngine.swift    # Vision VNDetectHumanBodyPoseRequest
│   │   ├── PoseKeypoints.swift          # Keypoint wrapper + ratio logic
│   │   ├── DrinkClassifier.swift        # State machine for gestures
│   │   └── PresenceDetector.swift       # Face detection + state
│   ├── PowerMonitor.swift               # IOKit battery monitoring
│   ├── ReminderEngine.swift             # Scheduled notifications
│   ├── HydrationStore.swift             # SwiftData persistence
│   ├── CloudKitSync.swift               # iCloud configuration
│   ├── DataExporter.swift               # CSV/JSON export
│   ├── CatOverlayController.swift       # Sprite animation + window
│   └── CatViewModel.swift               # Animation state
├── Views/
│   ├── DashboardView.swift              # Main UI (Today + Trends)
│   ├── SettingsView.swift               # Settings panel
│   ├── MenuBarPopoverView.swift         # Popover content
│   ├── MenuBarStatusLabel.swift         # Status text
│   ├── OnboardingView.swift             # First-run setup
│   ├── PermissionDeniedView.swift       # Camera denied state
│   ├── CameraStatusBadge.swift          # Badge indicator
│   ├── CatSpriteView.swift              # Cat animation sprite
│   └── Charts/
│       ├── DailyBarChart.swift          # 7-day bars
│       ├── WeeklyTrendChart.swift       # 4-week rolling
│       ├── HourlyHeatmap.swift          # Hour 0–23 heatmap
│       └── StreakCard.swift             # Streak display
└── Resources/
    └── PrivacyInfo.xcprivacy           # Privacy manifest
```

## Naming Conventions

| Category | Convention | Example |
|----------|-----------|---------|
| **Classes/Structs** | PascalCase | `DrinkClassifier`, `PoseKeypoints` |
| **Enums** | PascalCase | `CameraState`, `PresenceState` |
| **Properties** | camelCase | `targetFPS`, `onDrinkDetected` |
| **Functions** | camelCase | `requestPermissionAndStart()`, `setFPS()` |
| **Constants** | camelCase (if property) or UPPER_SNAKE (if global) | `ratioThreshold`, `CONTAINER_ID` |
| **Files (.swift)** | PascalCase (match primary type) | `CameraService.swift` |
| **Tests** | {TypeName}Tests.swift | `DrinkClassifierTests.swift` |

## Type System & Thread Safety

### MainActor Annotation
Classes handling UI state use `@MainActor`:

```swift
@MainActor
@Observable
final class DrinkClassifier { ... }
```

**Rule:** Any Observable state (Binding target) must be @MainActor.

### Sendable & Thread Isolation
Services crossing threads use `nonisolated(unsafe)`:

```swift
@MainActor
final class CameraService: NSObject {
    nonisolated(unsafe) var onFrame: (@Sendable (CVPixelBuffer) -> Void)?
    // ↑ Called from sessionQueue, stored on MainActor
}
```

**Rule:** Document unsafe crossings with comments explaining queue ownership.

### Observable Pattern
UI-reactive state uses `@Observable` macro (iOS 17+, macOS 14+):

```swift
@MainActor @Observable final class AppState {
    var todayTotal: Int = 0
}
```

Enables SwiftUI `@State` binding without ObservedObject boilerplate.

## Architecture Patterns

### Service Layer Isolation
Each service owns a single responsibility:

| Service | Responsibility |
|---------|-----------------|
| CameraService | Webcam capture lifecycle |
| PoseDetectionEngine | Vision frame processing |
| DrinkClassifier | Drink gesture recognition |
| PowerMonitor | Battery monitoring + throttling |
| HydrationStore | Data persistence |
| CloudKitSync | iCloud configuration |

**Rule:** No cross-service coupling. Use callbacks (closure properties) for events.

### Callback Pattern
Services notify observers via closures:

```swift
var onDrinkDetected: (() -> Void)?
var onPresenceChange: ((PresenceState) -> Void)?
var onThrottleChange: ((Double) -> Void)?
```

Called synchronously from service queue, marshalled to MainActor by caller if needed.

### State Machines
Gesture recognition uses explicit state enums:

```swift
private enum ClassifierState {
    case idle
    case candidate(since: Date)
    case cooldown(until: Date)
}
```

**Rule:** State transitions guarded by exhaustive switch statements.

## Error Handling

### Try-Catch
Vision/AVFoundation calls wrapped in try?:

```swift
let request = VNDetectHumanBodyPoseRequest()
let handler = VNImageRequestHandler(cvPixelBuffer: buffer, ...)
try? handler.perform([request])  // Graceful failure
```

**Rationale:** Vision failures are transient (lighting, no pose detected). Silent retry next frame.

### Permission Handling
Camera permission checked before access:

```swift
switch CameraPermissionHelper.currentStatus {
case .authorized:    startCapture()
case .notDetermined: let granted = await request(); if granted { start() }
case .denied:        state = .denied
case .restricted:    state = .restricted
}
```

**Rule:** Never assume permission granted.

## Testing Strategy

### Unit Test Structure
Test each service in isolation:

```swift
class DrinkClassifierTests: XCTestCase {
    var classifier: DrinkClassifier!
    
    override func setUp() {
        classifier = DrinkClassifier()
    }
    
    func testIDLEToCandidateTransition() {
        let keypoints = PoseKeypoints(minWristToNoseRatio: 0.3)
        classifier.evaluate(keypoints: keypoints)
        // Assert state changed
    }
}
```

**Coverage target:** ≥80% critical paths (gesture detection, state transitions, persistence).

### Test Data
Use real Vision observations or mocked PoseKeypoints:

```swift
let obs = VNRecognizedPointObservation(...)  // Real or test
let kp = PoseKeypoints(observation: obs)
classifier.evaluate(keypoints: kp)
```

**Rule:** No fake state; use real Vision API or verified mocks.

## Performance Guidelines

### Frame Latency Budget
- Camera capture: <10ms
- Pose detection: <100ms
- Heuristic (ratio): <1ms
- Classifier state machine: <1ms
- **Total per frame:** <115ms target (fits the 200ms 5fps budget; not benchmarked in this repo)

### Memory Bounds
- CVPixelBuffer reused by AVFoundation (no copy)
- Vision requests autoreleased per frame
- SwiftData lazy-loads relations on demand
- **Idle footprint:** <150MB

### Power Consumption
- 5fps baseline: ~25% GPU on M1
- 1fps (low power): ~5% GPU
- 0fps (critical): Camera paused entirely

## Documentation Standards

### Code Comments
Comment **why**, not what:

```swift
// GOOD: Explains design intent
// Presence check every 150 frames (≈30s @ 5fps) balances CPU vs responsiveness
if frameCount % presenceInterval == 0 { ... }

// BAD: Restates code
// Divide frame count by interval
if frameCount % presenceInterval == 0 { ... }
```

**Rule:** Complex heuristics (e.g., 0.4 ratio threshold) get comments explaining origin.

### Function Documentation
Use `///` doc comments for public APIs:

```swift
/// Start camera capture and request permission if needed.
/// - Throws: Never; permission denial is handled via state property.
@MainActor
func requestPermissionAndStart() async { ... }
```

### Invariants
Document state preconditions:

```swift
// MARK: - Private
// All AVFoundation work runs on sessionQueue to satisfy 
// AVFoundation's single-queue requirement.
private func startCapture() { ... }
```

## Modularity & File Size

**Target:** Keep Swift files ≤200 LOC for optimal context management.

| File | LOC | Rationale |
|------|-----|-----------|
| CameraService.swift | 111 | Single service, cohesive |
| PoseDetectionEngine.swift | 45 | Simple frame dispatch |
| DrinkClassifier.swift | 50 | Isolated state machine |
| DashboardView.swift | 180+ | Candidate for splitting (today vs trends subviews) |

**Rule:** If file exceeds 200 LOC, consider extracting subviews or utility functions.

## Security & Privacy

### Camera Access
- Request permission explicitly
- Document in PrivacyInfo.xcprivacy
- Never store raw pixel buffers to disk
- CVPixelBuffer released after Vision processing

### Data Storage
- SwiftData uses encrypted local DB (macOS keychain)
- CloudKit syncs over TLS 1.3
- No telemetry, no external API calls
- User can revoke camera permission anytime

**Rule:** No personally identifying info in logs.

## Build & CI/CD

### Xcode Build
```bash
xcodebuild -scheme HydrationCat -configuration Release
```

### Tests
```bash
xcodebuild test -scheme HydrationCat
```

**Success Criteria:**
- 0 errors, 0 warnings
- 15 unit tests
- Code coverage ≥80% (critical paths)

### Code Review Checklist
- [ ] Follows naming conventions
- [ ] Thread safety enforced (MainActor, Sendable, nonisolated)
- [ ] Error handling present (no crashes on bad input)
- [ ] Tests added/updated
- [ ] Performance acceptable (<115ms per frame)
- [ ] Privacy manifest updated if new APIs used
- [ ] No hardcoded secrets

## Dependencies

- **SwiftUI** — UI framework
- **SwiftData** — Type-safe ORM
- **Vision** — Pose detection
- **AVFoundation** — Camera capture
- **IOKit** — Battery monitoring
- **Charts** (Swift Charts) — Dashboard visualization
- **CloudKit** — iCloud sync

**Rule:** Minimize external dependencies. Prefer Apple frameworks.

## Git Commit Conventions

Use conventional commits:

```
feat: add hourly heatmap chart
fix: recover from Vision API timeout
docs: update architecture
refactor: extract presence detection logic
test: add DrinkClassifier edge case coverage
```

**Rule:** Keep commits focused on single concern.
