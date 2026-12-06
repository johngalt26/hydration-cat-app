import SwiftUI
import Charts

struct HourlyHeatmap: View {
    // Array of 24 elements (hour 0-23) with ml total
    let hourlyTotals: [Int]

    private var maxValue: Int { hourlyTotals.max() ?? 1 }

    var body: some View {
        Chart {
            ForEach(0..<24, id: \.self) { hour in
                BarMark(
                    x: .value("Hour", hour),
                    y: .value("ml", hourlyTotals[hour])
                )
                .foregroundStyle(barColor(for: hourlyTotals[hour]))
                .cornerRadius(2)
            }
        }
        .chartXAxis {
            AxisMarks(values: [0, 6, 12, 18, 23]) {
                let value = $0.as(Int.self)!
                AxisValueLabel {
                    Text(hourLabel(value))
                        .font(.caption2)
                }
            }
        }
        .chartYAxis(.hidden)
        .frame(height: 80)
    }

    private func barColor(for value: Int) -> Color {
        let ratio = maxValue > 0 ? Double(value) / Double(maxValue) : 0
        return Color.blue.opacity(0.25 + ratio * 0.75)
    }

    private func hourLabel(_ hour: Int) -> String {
        hour == 0 ? "12am" : hour == 12 ? "12pm" : hour < 12 ? "\(hour)am" : "\(hour - 12)pm"
    }
}
