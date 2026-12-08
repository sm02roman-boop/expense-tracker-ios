import SwiftUI
import ExpenseTrackerCore

public struct SmoothLineChartView: View {
    public let data: [LabeledAmount]
    public let lineColor: Color
    public let gridColor: Color
    public let dotColor: Color
    public let currency: String
    public let drawDot: Bool
    public let drawTooltip: Bool

    @State private var selectedIndex: Int?

    public init(
        data: [LabeledAmount],
        lineColor: Color = .white,
        gridColor: Color = Color.white.opacity(0.12),
        dotColor: Color = AppThemePalette.primaryAccent,
        currency: String = "৳",
        drawDot: Bool = true,
        drawTooltip: Bool = true
    ) {
        self.data = data
        self.lineColor = lineColor
        self.gridColor = gridColor
        self.dotColor = dotColor
        self.currency = currency
        self.drawDot = drawDot
        self.drawTooltip = drawTooltip
    }

    public var body: some View {
        if data.isEmpty {
            EmptyView()
        } else {
            GeometryReader { geo in
                let width = geo.size.width
                let height = geo.size.height
                let maxVal = data.map(\.amount).max() ?? 1.0
                let minVal = data.map(\.amount).min() ?? 0.0
                let safeMax = maxVal == minVal ? maxVal + 1.0 : maxVal
                let range = safeMax - minVal

                let points: [CGPoint] = data.enumerated().map { idx, item in
                    let x: CGFloat = data.count > 1
                        ? width * 0.05 + (width * 0.9) * (CGFloat(idx) / CGFloat(data.count - 1))
                        : width / 2.0
                    let norm = (item.amount - minVal) / range
                    let y = height * 0.85 - (height * 0.65) * CGFloat(norm)
                    return CGPoint(x: x, y: y)
                }

                let activeIdx = selectedIndex ?? max(0, points.count - 2)

                ZStack {
                    Canvas { context, size in
                        // Grid lines
                        for i in 0...3 {
                            let y = size.height * 0.15 + (size.height * 0.7) * (CGFloat(i) / 3.0)
                            var gridPath = Path()
                            gridPath.move(to: CGPoint(x: 0, y: y))
                            gridPath.addLine(to: CGPoint(x: size.width, y: y))
                            context.stroke(gridPath, with: .color(gridColor), lineWidth: 1)
                        }

                        // Smooth Cubic Bezier Line
                        if let first = points.first {
                            var linePath = Path()
                            linePath.move(to: first)
                            for i in 0..<(points.count - 1) {
                                let p0 = points[i]
                                let p1 = points[i + 1]
                                let cx1 = p0.x + (p1.x - p0.x) / 2.0
                                let cx2 = p0.x + (p1.x - p0.x) / 2.0
                                linePath.addCurve(
                                    to: p1,
                                    control1: CGPoint(x: cx1, y: p0.y),
                                    control2: CGPoint(x: cx2, y: p1.y)
                                )
                            }
                            context.stroke(
                                linePath,
                                with: .color(lineColor),
                                style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round)
                            )
                        }
                    }

                    if drawDot, activeIdx < points.count {
                        let dotPoint = points[activeIdx]
                        let amount = data[activeIdx].amount

                        Circle()
                            .fill(dotColor.opacity(0.25))
                            .frame(width: 16, height: 16)
                            .position(dotPoint)

                        Circle()
                            .fill(dotColor)
                            .frame(width: 8, height: 8)
                            .position(dotPoint)

                        if drawTooltip {
                            Text("\(currency)\(String(format: "%.0f", amount))")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3)
                                .background(dotColor, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                                .position(
                                    x: min(max(dotPoint.x, 34), width - 34),
                                    y: max(dotPoint.y - 20, 14)
                                )
                        }
                    }
                }
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            guard !points.isEmpty else { return }
                            let nearest = points.enumerated().min(by: {
                                abs($0.element.x - value.location.x) < abs($1.element.x - value.location.x)
                            })?.offset
                            selectedIndex = nearest
                        }
                )
            }
            .frame(height: 160)
        }
    }
}
