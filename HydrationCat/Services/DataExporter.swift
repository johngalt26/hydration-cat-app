import Foundation
import AppKit

@MainActor
final class DataExporter {
    let store: HydrationStore

    init(store: HydrationStore) {
        self.store = store
    }

    func exportCSV() -> String {
        let events = store.allEvents()
        var lines = ["timestamp,volume_ml,source"]
        let fmt = ISO8601DateFormatter()
        for e in events {
            lines.append("\(fmt.string(from: e.timestamp)),\(e.volumeMl),\(e.sourceRaw)")
        }
        return lines.joined(separator: "\n")
    }

    func exportJSON() -> Data? {
        let events = store.allEvents()
        let fmt = ISO8601DateFormatter()
        let dicts: [[String: Any]] = events.map { e in
            ["timestamp": fmt.string(from: e.timestamp),
             "volume_ml": e.volumeMl,
             "source": e.sourceRaw]
        }
        return try? JSONSerialization.data(withJSONObject: dicts, options: .prettyPrinted)
    }

    func presentSavePanel(content: String, suggestedName: String, ext: String) {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = suggestedName
        panel.allowedContentTypes = [ext == "csv" ? .commaSeparatedText : .json]
        panel.begin { response in
            guard response == .OK, let url = panel.url else { return }
            try? content.write(to: url, atomically: true, encoding: .utf8)
        }
    }

    func presentJSONSavePanel() {
        guard let data = exportJSON(),
              let str = String(data: data, encoding: .utf8) else { return }
        presentSavePanel(content: str, suggestedName: "hydration-export.json", ext: "json")
    }

    func presentCSVSavePanel() {
        presentSavePanel(content: exportCSV(), suggestedName: "hydration-export.csv", ext: "csv")
    }
}
