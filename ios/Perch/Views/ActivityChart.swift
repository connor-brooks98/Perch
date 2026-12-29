import Charts
import SwiftUI

/// Visits in each hour of the day. Drag across it to read one hour.
struct ActivityChart: View {
    let hours: [Int]
    @State private var selected: Int?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(caption)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .monospacedDigit()
            Chart(hours.enumerated(), id: \.offset) { hour, visits in
                RectangleMark(
                    xStart: .value("Hour", Double(hour) - 0.33),
                    xEnd: .value("Hour", Double(hour) + 0.33),
                    yStart: .value("Visits", 0),
                    yEnd: .value("Visits", visits)
                )
                    .foregroundStyle(.tint)
                    .opacity(selected == nil || selected == hour ? 1 : 0.35)
                    .clipShape(.rect(topLeadingRadius: 3, topTrailingRadius: 3))
                    .accessibilityLabel(Hour.label(hour))
                    .accessibilityValue(Text("^[\(visits) visit](inflect: true)"))
            }
            .chartXScale(domain: -0.5...23.5)
            .chartXSelection(value: $selected)
            .chartYAxis(.hidden)
            .chartXAxis {
                AxisMarks(values: [0, 6, 12, 18]) { value in
                    AxisGridLine()
                    AxisValueLabel(anchor: .topLeading) {
                        if let hour = value.as(Int.self) { Text(Hour.label(hour)) }
                    }
                }
            }
            .frame(height: 96)
        }
    }

    private var caption: AttributedString {
        guard let selected, hours.indices.contains(selected) else {
            return AttributedString(localized: "By the hour")
        }
        return AttributedString(localized: "\(Hour.label(selected)): ^[\(hours[selected]) visit](inflect: true)")
    }
}
