# Hydration Cat — Project Overview & PDR

## Project Summary

**Hydration Cat** is a native macOS water intake tracker that uses AI-powered pose detection to automatically recognize drinking gestures via the built-in webcam. The app displays habit analytics, sends smart reminders, and syncs data via CloudKit for cross-device continuity.

**Target:** macOS App Store (product intent)
**Status:** MVP code complete (Phases 1–3) for local build & run. Not an App Store submission package: bundle ID and iCloud container are placeholders, and signing is up to whoever builds it.
**Build State:** 15 unit tests

## Product Vision

### Problem
Users forget to drink water consistently. Manual logging is friction-heavy. Existing trackers offer no passive sensing.

### Solution
Leverage Vision framework to detect drinking gestures (wrist-to-mouth pose) automatically. Provide zero-friction logging + intelligent reminders that pause when user is absent. Sync across Apple devices via CloudKit.

### Key Features
1. **Automatic Detection** — Webcam pose detection runs 24/7 (with battery throttling)
2. **Smart Reminders** — Scheduled notifications, pause during absence
3. **Analytics Dashboard** — Daily/weekly trends, streaks, hourly heatmap
4. **Data Export** — CSV/JSON export via native file picker
5. **CloudKit Sync** — Optional iCloud sync with graceful local fallback
6. **Menu Bar Integration** — Quick-access popover from menu bar
7. **Privacy-First** — All processing on-device, no external APIs

## Functional Requirements

### FR1: Camera & Pose Detection
- **Requirement:** Capture webcam @ 5fps (default), adjustable via power state
- **Acceptance:** Vision framework detects human pose keypoints (wrist, nose, elbow, shoulder) each frame
- **Success Metric:** <100ms latency per frame, <5% CPU idle machine

### FR2: Drink Detection
- **Requirement:** Recognize drinking gesture when wrist-to-nose distance ratio < 0.4 sustained ≥ 1.5s
- **Acceptance:** State machine (IDLE → CANDIDATE → COOLDOWN) with 180s cooldown between detections
- **Success Metric (target):** ≥90% true positive rate, <5% false positives (no evaluation video or data in this repo)

### FR3: Presence Awareness
- **Requirement:** Detect face presence via sparse face detection (~30s intervals)
- **Acceptance:** Pause reminders when user absent, resume when present
- **Success Metric:** Correct state transitions within 30–60s

### FR4: Hydration Logging
- **Requirement:** Record drink events (timestamp, volume, source: manual/detected/reminder)
- **Acceptance:** SwiftData models persist locally, CloudKit optional
- **Success Metric:** 0 data loss in 30-day test

### FR5: Analytics Dashboard
- **Requirement:** Display today's intake vs goal, 7-day bar chart, 4-week trend, hourly heatmap, streaks
- **Acceptance:** Charts update real-time as data changes
- **Success Metric:** <500ms re-render on data update

### FR6: Data Export
- **Requirement:** Export all events to CSV or JSON via native file picker
- **Acceptance:** ISO8601 timestamps, consistent schema
- **Success Metric:** Valid output in all tested tools (Excel, Python pandas)

### FR7: Power Awareness
- **Requirement:** Throttle camera FPS based on battery state
- **Acceptance:** 5fps (normal), 1fps (low <20%), 0fps (critical <10%), 5fps (AC)
- **Success Metric (target):** ~30% battery savings in low-power mode vs baseline

### FR8: Cross-Device Sync
- **Requirement:** Optional CloudKit sync to private container
- **Acceptance:** Graceful fallback to local-only if iCloud unavailable
- **Success Metric:** 100% data fidelity on sync, <5s sync latency

## Non-Functional Requirements

### NFR1: Performance
- Camera capture: <100ms latency
- Pose detection: <150ms per frame (Vision framework)
- UI responsiveness: <16ms frame time (60fps)
- Memory footprint: <150MB idle, <250MB peak

### NFR2: Reliability
- Uptime: 99.5% (camera can pause gracefully)
- Data durability: All SwiftData writes persist via fsync
- Error recovery: Graceful degradation if camera unavailable

### NFR3: Privacy & Security
- No telemetry, no external API calls
- Webcam access explicit, per Apple privacy manifest
- CloudKit uses end-to-end encryption (Apple managed)
- User can revoke camera permission anytime

### NFR4: Compatibility
- **OS:** macOS 14+ (Sonoma+)
- **Hardware:** Intel/Apple Silicon
- **Accessibility:** VoiceOver support for UI, keyboard navigation

### NFR5: Maintainability
- Code modularized by concern (Services, Models, Views)
- Test coverage: ≥80% critical paths
- Documentation: Architecture + API docs current

## Architecture Decisions

| Decision | Rationale | Trade-off |
|----------|-----------|-----------|
| Vision (not ML Core) | Real-time, on-device, no model mgmt | Less accurate than deep learning |
| GCD + MainActor isolation | Thread-safe, clear concurrency model | Slightly verbose threading code |
| SwiftData + CloudKit | Type-safe ORM, automatic iCloud sync | Vendor lock-in (Apple only) |
| Menu bar + PopoverView | Quick access, minimal footprint | Limited dashboard in popover |
| Wrist-to-nose ratio heuristic | Simple, real-time, no training data | False positives if arm raised |
| 5fps baseline | Balances accuracy & power consumption | Misses rapid gestures |
| Sparse presence check (30s) | Reduces CPU, acceptable UX | Delay before pause takes effect |

## Implementation Phases (COMPLETED)

### Phase 1: Skeleton & Models ✓
- SwiftUI app shell, menu bar integration
- SwiftData schema (DrinkEvent, UserProfile, DailyGoal)
- Basic UI (onboarding, settings, empty dashboard)

### Phase 2: Camera Detection Pipeline ✓
- CameraService: AVFoundation capture, permission handling
- PoseDetectionEngine: Vision VNDetectHumanBodyPoseRequest
- DrinkClassifier: State machine for gesture recognition
- PresenceDetector: Face detection for pause logic
- PowerMonitor: Battery-aware FPS throttling

### Phase 3: Polish + CloudKit + Ship ✓
- DashboardView: Today + Trends tabs with real data
- Charts: DailyBarChart, WeeklyTrendChart, HourlyHeatmap, StreakCard
- CloudKitSync: Private container with local fallback
- DataExporter: CSV/JSON export via NSSavePanel
- PrivacyInfo.xcprivacy manifest
- Tests: 15 unit tests

## Success Metrics (Target)

These are design targets. Apart from the unit test count, none of them is backed by recorded measurements or fixtures in this repo.

| Metric | Target | Status |
|--------|--------|--------|
| Build clean | Yes | Builds in Xcode (verify locally) |
| Unit tests | 15 (10 DrinkClassifier + 5 HydrationStore) | In repo |
| Pose detection accuracy | ≥90% | Target — not measured |
| False positive rate | <5% | Target — not measured |
| Average detection latency | <200ms | Target — not measured |
| Battery life (low power) | +30% vs baseline | Target — not measured |
| CloudKit sync fidelity | 100% | Target — CloudKit optional, not provisioned here |
| First-run setup time | <2 min | Target |

## Known Limitations

1. **Gesture Recognition:** Wrist-to-nose ratio heuristic fails if user arm raised for other reasons (hand-to-face scratch, phone use, etc.)
2. **Lighting:** Vision keypoint detection degrades in low light; works best in office/home lighting
3. **Multiple People:** Only detects nearest person; presence state may flicker if multiple people near camera
4. **CloudKit Availability:** Falls back to local-only if iCloud unavailable; manual re-sync not exposed to UI
5. **Power States:** Sparse presence check (~30s) means reminders may pause with 30s delay after user leaves
6. **macOS Only:** No iOS/watchOS companion (out of scope)

## Deployment Checklist

- [ ] App builds clean (no warnings) — verify on your machine
- [ ] Tests pass (15 unit tests) — verify on your machine
- [ ] Replace placeholder bundle ID (`com.example.hydrationcat`) and set your own signing team
- [x] Camera permission declared in Info.plist
- [x] PrivacyInfo.xcprivacy manifest created
- [x] Example CloudKit container ID in the project (`iCloud.com.example.hydrationcat`); replace with your own to enable sync

## Future Roadmap (Post-MVP)

### Phase 4: Intelligence (future / unscheduled)
- Predict hydration needs based on activity level
- Recommend optimal reminder times
- Export insights (dehydration risk scores)

### Phase 5: Integrations (future / unscheduled)
- Apple Health framework integration
- Healthkit water data export
- Calendar availability awareness

### Phase 6: Wearable Support (future / unscheduled)
- watchOS companion app + WatchKit
- Quick drink logging from watch
- Watch-to-phone sync via CloudKit

### Phase 7: Community & Insights (future / unscheduled)
- Anonymous aggregated stats
- Leaderboards (opt-in)
- Hydration challenge events

## Risk Assessment

| Risk | Impact | Probability | Mitigation |
|------|--------|-------------|-----------|
| Vision API unavailable | Critical | Low | Fall back to manual logging only |
| CloudKit sync fails | High | Medium | Graceful local-only mode, retry logic |
| Battery drain excessive | High | Medium | Throttle FPS, add power mode UI |
| False detections annoy users | Medium | High | Tune thresholds, add manual override |
| macOS camera access revoked | High | Low | Detect, show UI prompt to re-enable |
| Low light environment | Medium | Medium | Add app brightness filter hint, document requirements |

## Acceptance Criteria for Shipping

1. Build compiles without errors/warnings
2. All 15 unit tests passing
3. Manual QA: drink detection works on 3+ lighting conditions
4. Manual QA (optional): CloudKit sync works with your own iCloud container, or local-only fallback works
5. Privacy manifest accurate (no undeclared API usage)
6. No crash on camera permission denial
7. No data loss in 1-week battery drain test
8. Menu bar icon appears within 5s of app launch

**Current Status:** MVP code complete; the criteria above have not been signed off for an App Store release. Build and run locally; sign with your own Apple team and container if you want to distribute.
