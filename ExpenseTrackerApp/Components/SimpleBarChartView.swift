import SwiftUI
import ExpenseTrackerCore

public struct SimpleBarChartView: View {
    @Environment(\.appPalette) private var palette
    public let data: [LabeledAmount]

    public init(data: [LabeledAmount]) {
        self.data = data
    }

    public var body: some View {
        if data.isEmpty {
            EmptyView()
        } else {
            let maxVal = max(1.0, data.map(\.amount).max() ?? 1.0)
            let barColors: [Color] = [
                AppThemePalette.primaryAccent,
                palette.textPrimary,
                palette.textSecondary,
                Color(hex: "#94A3B8"),
                palette.cardSurface
            ]

            HStack(alignment: .bottom, spacing: 10) {
                ForEach(Array(data.enumerated()), id: \.element.id) { index, item in
                    let fraction = max(0.05, min(1.0, item.amount / maxVal))
                    let color = barColors[index % barColors.count]
                    VStack(spacing: 6) {
                        ZStack(alignment: .bottom) {
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(palette.cardSurface)
                                .frame(height: 120)

                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(
                                    LinearGradient(
                                        colors: [color, color.opacity(0.85)],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                )
                                .frame(height: 120 * fraction)
                        }
                        Text(item.label)
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(palette.textSecondary)
                            .lineLimit(1)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .frame(height: 150)
        }
    }
}
