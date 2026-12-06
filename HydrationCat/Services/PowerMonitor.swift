import IOKit.ps
import Foundation

enum PowerState: Sendable, Equatable {
    case unknown, acPowered, batteryNormal, batteryLow, batteryCritical
}

@MainActor
@Observable
final class PowerMonitor {
    private(set) var powerState: PowerState = .unknown
    var onThrottleChange: ((Double) -> Void)?
    private var timer: Timer?

    var recommendedFPS: Double {
        switch powerState {
        case .batteryCritical: return 0.0
        case .batteryLow:      return 1.0
        default:               return 5.0
        }
    }

    func start() {
        refresh()
        timer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in self?.refresh() }
        }
        RunLoop.main.add(timer!, forMode: .common)
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    private func refresh() {
        let info = IOPSCopyPowerSourcesInfo().takeRetainedValue()
        let list = IOPSCopyPowerSourcesList(info).takeRetainedValue() as [CFTypeRef]

        guard let first = list.first,
              let desc = IOPSGetPowerSourceDescription(info, first)
                           .takeUnretainedValue() as? [String: Any] else {
            powerState = .unknown
            return
        }

        let isAC       = (desc[kIOPSPowerSourceStateKey] as? String) == kIOPSACPowerValue
        let capacity   = desc[kIOPSCurrentCapacityKey] as? Int ?? 100

        let old = powerState
        powerState = isAC ? .acPowered : (capacity >= 20 ? .batteryNormal : (capacity >= 10 ? .batteryLow : .batteryCritical))

        if powerState != old { onThrottleChange?(recommendedFPS) }
    }
}
