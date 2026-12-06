import SwiftUI
import Charts

struct WeeklyTrendChart: View {
    let weeklyTotals: [(weekStart: Date, total: Int)]

    var body: some View {
        Chart {
            ForEach(weeklyTotals, id: \.weekStart) { entry in
                LineMark(
                    x: .value("Week", entry.weekStart, unit: .weekOfYear),
                    y: .value("ml", entry.total)
                )
                .symbol(.circle)
                .foregroundStyle(.blue)

                AreaMark(
                    x: .value("Week", entry.weekStart, unit: .weekOfYear),
                    y: .value("ml", entry.total)
                )
                .foregroundStyle(.blue.opacity(0.12))
            }
        }
        .chartXAxis {
            AxisMarks(values: .stride(by: .weekOfYear)) {
                AxisValueLabel(format: .dateTime.month(.abbreviated).day())
                    .font(.caption2)
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading) {
                AxisValueLabel()
                    .font(.caption2)
                AxisGridLine()
            }
        }
        .frame(height: 100)
    }
}
