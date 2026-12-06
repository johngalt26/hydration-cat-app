import SwiftUI
import Charts

struct DailyBarChart: View {
    let dailyTotals: [(date: Date, total: Int)]
    let goalMl: Int

    var body: some View {
        Chart {
            ForEach(dailyTotals, id: \.date) { entry in
                BarMark(
                    x: .value("Day", entry.date, unit: .day),
                    y: .value("ml", entry.total)
                )
                .foregroundStyle(barColor(for: entry.total))
                .cornerRadius(3)
            }
            RuleMark(y: .value("Goal", goalMl))
                .lineStyle(StrokeStyle(lineWidth: 1, dash: [4]))
                .foregroundStyle(.orange.opacity(0.7))
                .annotation(position: .trailing, alignment: .leading) {
                    Text("Goal")
                        .font(.caption2)
                        .foregroundStyle(.orange.opacity(0.7))
                }
        }
        .chartXAxis {
            AxisMarks(values: .stride(by: .day)) {
                AxisValueLabel(format: .dateTime.weekday(.abbreviated))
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
        .frame(height: 120)
    }

    private func barColor(for total: Int) -> Color {
        total >= goalMl ? .green : (total >= goalMl / 2 ? .blue : .red.opacity(0.7))
    }
}
