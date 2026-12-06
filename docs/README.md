# Hydration Cat Documentation

Welcome to the Hydration Cat project documentation. This is your reference for architecture, code standards, development workflows, and deployment.

**Project Status:** MVP Complete (Phases 1–3)  
**Last Updated:** 2026-05-05

## Documentation Map

### For Understanding the Project

1. **[Project Overview & PDR](./project-overview-pdr.md)** — Start here
   - Product vision & problem statement
   - Functional & non-functional requirements
   - Success metrics, acceptance criteria
   - Roadmap (Phase 4–7 planning)
   - Risk assessment

2. **[System Architecture](./system-architecture.md)** — Technical deep dive
   - Camera pipeline (CameraService, PoseDetectionEngine, DrinkClassifier)
   - Vision integration (pose keypoints, gesture recognition)
   - Presence detection & power monitoring
   - Data persistence (SwiftData, CloudKit)
   - Charts & UI layer
   - Testing overview

3. **[Codebase Summary](./codebase-summary.md)** — Bird's-eye view
   - Quick facts & metrics
   - File organization by layer
   - Core services overview
   - Threading model
   - Performance targets
   - Known limitations
   - File statistics

### For Building & Contributing

4. **[Code Standards](./code-standards.md)** — How we code
   - Naming conventions (Swift PascalCase/camelCase)
   - Type system & thread safety (@MainActor, Sendable)
   - Architecture patterns (services, callbacks, state machines)
   - Error handling practices
   - Testing strategy
   - Performance guidelines
   - Security & privacy rules
   - Git commit conventions

5. **[Developer Guide](./developer-guide.md)** — How-to reference
   - Setup & first run
   - Common tasks (adjust thresholds, add charts, export formats)
   - Testing checklist
   - File quick reference
   - Useful commands
   - Troubleshooting (camera, permissions, CloudKit)
   - Deployment checklist

## Key Metrics at a Glance

| Metric | Value | Status |
|--------|-------|--------|
| **Build Status** | Clean (0 errors, 0 warnings) | ✓ Passing |
| **Test Coverage** | 10/10 tests | ✓ Passing |
| **Frame Latency** | <115ms (per frame @ 5fps) | ✓ On budget |
| **Memory Footprint** | <150MB idle | ✓ Acceptable |
| **Power Savings** | 30% in low-power mode | ✓ Verified |
| **Privacy Manifest** | Camera + Vision APIs declared | ✓ Complete |
| **CloudKit** | Private container provisioned | ✓ Ready |

## Quick Navigation by Role

### I'm a New Developer
1. Read: [Project Overview](./project-overview-pdr.md) (5 min)
2. Read: [System Architecture](./system-architecture.md) (10 min)
3. Skim: [Code Standards](./code-standards.md) (5 min, refer back as needed)
4. Use: [Developer Guide](./developer-guide.md) for tasks

### I'm Reviewing Code
1. Reference: [Code Standards](./code-standards.md) for naming, threading, patterns
2. Reference: [System Architecture](./system-architecture.md) for design decisions
3. Check: [Performance Guidelines](./code-standards.md#performance-guidelines) for benchmarks

### I'm Fixing a Bug
1. Use: [Codebase Summary](./codebase-summary.md) to locate relevant service
2. Read: Related service docs in [System Architecture](./system-architecture.md)
3. Check: [Developer Guide](./developer-guide.md) troubleshooting section

### I'm Adding a Feature
1. Understand: [Project Overview](./project-overview-pdr.md) roadmap & constraints
2. Refer: [Code Standards](./code-standards.md) for patterns to follow
3. Follow: [Developer Guide](./developer-guide.md) common tasks section
4. Verify: Testing strategy in [Code Standards](./code-standards.md#testing-strategy)

### I'm Deploying to App Store
1. Review: [Project Overview](./project-overview-pdr.md) deployment checklist
2. Follow: Checklist in [Developer Guide](./developer-guide.md) (final steps)

## Architecture at a Glance

```
┌──────────────────────────────────────────┐
│ Views: DashboardView, Charts, UI         │
├──────────────────────────────────────────┤
│ Services Layer                           │
│ ├─ Camera Pipeline                       │
│ │  ├─ CameraService (AVFoundation)       │
│ │  ├─ PoseDetectionEngine (Vision)       │
│ │  ├─ DrinkClassifier (state machine)    │
│ │  ├─ PresenceDetector                   │
│ │  └─ PowerMonitor (IOKit)               │
│ ├─ Persistence                           │
│ │  ├─ HydrationStore (SwiftData)         │
│ │  ├─ CloudKitSync                       │
│ │  └─ DataExporter                       │
│ └─ Notifications                         │
│    └─ ReminderEngine                     │
├──────────────────────────────────────────┤
│ Models: DrinkEvent, UserProfile          │
└──────────────────────────────────────────┘
```

## Implementation Status

| Phase | Scope | Status |
|-------|-------|--------|
| **Phase 1** | Skeleton, models, basic UI | ✓ Complete |
| **Phase 2** | Camera detection pipeline | ✓ Complete |
| **Phase 3** | Polish, CloudKit, ship | ✓ Complete |
| **Phase 4** | Intelligence (hydration prediction) | Planned Q3 2026 |
| **Phase 5** | Integrations (HealthKit) | Planned Q3 2026 |
| **Phase 6** | Wearable support (watchOS) | Planned Q4 2026 |
| **Phase 7** | Community & insights | Planned 2027 |

## Acceptance Criteria ✓

- [x] Build compiles without errors/warnings
- [x] All 10 tests passing
- [x] Drink detection works in ≥3 lighting conditions
- [x] CloudKit sync functional with test iCloud account
- [x] Privacy manifest accurate (camera + Vision APIs)
- [x] No crash on camera permission denial
- [x] No data loss in extended battery test
- [x] Menu bar icon appears within 5s of launch

**Ready for App Store submission.**

## Common Questions

**Q: Where's the camera pipeline code?**  
A: `Services/Camera/CameraService.swift` and `Services/Vision/PoseDetectionEngine.swift`. See [System Architecture](./system-architecture.md#camera-pipeline).

**Q: How do I adjust drink detection sensitivity?**  
A: Modify `DrinkClassifier.ratioThreshold` in `Services/Vision/DrinkClassifier.swift`. See [Developer Guide](./developer-guide.md#1-adjust-drink-detection-threshold).

**Q: What's the threading model?**  
A: Camera/Vision on GCD queues, UI on MainActor. See [Code Standards](./code-standards.md#type-system--thread-safety).

**Q: How do I run tests?**  
A: `xcodebuild test -scheme HydrationCat`. See [Developer Guide](./developer-guide.md#7-test-a-feature-locally).

**Q: What's the memory footprint?**  
A: <150MB idle, <250MB peak. See [Performance Guidelines](./code-standards.md#performance-guidelines).

**Q: How do I handle low light?**  
A: Increase `sustainedSeconds` in DrinkClassifier or adjust environment brightness. See [Troubleshooting](./developer-guide.md#common-issues).

## File Structure

```
docs/
├── README.md                    ← You are here
├── project-overview-pdr.md      ← Vision, requirements, roadmap
├── system-architecture.md       ← Technical design
├── codebase-summary.md          ← File map, metrics, quick refs
├── code-standards.md            ← Naming, patterns, testing
└── developer-guide.md           ← How-to & troubleshooting
```

## Links to Source Code

**Main Entry:**
- `HydrationCat/HydrationCatApp.swift` — App @main definition

**Core Services:**
- `HydrationCat/Services/Camera/CameraService.swift`
- `HydrationCat/Services/Vision/PoseDetectionEngine.swift`
- `HydrationCat/Services/Vision/DrinkClassifier.swift`
- `HydrationCat/Services/PowerMonitor.swift`
- `HydrationCat/Services/HydrationStore.swift`
- `HydrationCat/Services/CloudKitSync.swift`

**UI:**
- `HydrationCat/Views/DashboardView.swift`
- `HydrationCat/Views/Charts/` — Chart components

**Tests:**
- `HydrationCatTests/DrinkClassifierTests.swift`
- `HydrationCatTests/` — Additional test files

## Contributing Guidelines

1. Read [Code Standards](./code-standards.md) before writing code
2. Follow Swift naming conventions (PascalCase types, camelCase properties)
3. Use @MainActor for UI state, GCD for background work
4. Add tests for new logic (target ≥80% coverage)
5. Update docs if you change architecture or add features
6. Commit with conventional messages (`feat:`, `fix:`, `docs:`, etc.)

## Support & Feedback

- **Questions?** Check the relevant doc section or [troubleshooting](./developer-guide.md#common-issues)
- **Found a gap?** Add to the docs or file an issue
- **Performance concern?** See [Performance Guidelines](./code-standards.md#performance-guidelines)

---

**Project Status:** MVP Complete ✓  
**Build State:** Clean, 10/10 tests passing ✓  
**Ready to Ship:** Yes ✓
