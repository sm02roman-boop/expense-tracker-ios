import Foundation
import ExpenseTrackerCore
#if canImport(UIKit)
import UIKit
#endif

public enum PDFExporter {
    public static func exportAllData(
        expenses: [Expense],
        debtsDues: [DebtDue],
        currency: String = "৳"
    ) -> Data {
        #if canImport(UIKit)
        let pageWidth: CGFloat = 595
        let pageHeight: CGFloat = 842
        let pageRect = CGRect(x: 0, y: 0, width: pageWidth, height: pageHeight)
        let renderer = UIGraphicsPDFRenderer(bounds: pageRect)

        let marginStart: CGFloat = 40
        let marginEnd: CGFloat = 40
        let marginTop: CGFloat = 50
        let marginBottom: CGFloat = 50
        let contentWidth = pageWidth - marginStart - marginEnd

        let titleAttrs: [NSAttributedString.Key: Any] = [
            .font: UIFont.boldSystemFont(ofSize: 18),
            .foregroundColor: UIColor.black
        ]
        let sectionAttrs: [NSAttributedString.Key: Any] = [
            .font: UIFont.boldSystemFont(ofSize: 14),
            .foregroundColor: UIColor.black
        ]
        let headerAttrs: [NSAttributedString.Key: Any] = [
            .font: UIFont.boldSystemFont(ofSize: 11),
            .foregroundColor: UIColor.black
        ]
        let textAttrs: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 9),
            .foregroundColor: UIColor.black
        ]
        let boldTextAttrs: [NSAttributedString.Key: Any] = [
            .font: UIFont.boldSystemFont(ofSize: 9),
            .foregroundColor: UIColor.black
        ]

        let sdf = DateFormatter()
        sdf.locale = Locale(identifier: "en_US_POSIX")
        sdf.dateFormat = "yyyy-MM-dd HH:mm:ss"

        let shortSdf = DateFormatter()
        shortSdf.locale = Locale(identifier: "en_US_POSIX")
        shortSdf.dateFormat = "yyyy-MM-dd"

        return renderer.pdfData { context in
            var yPosition = marginTop

            func drawLine(at y: CGFloat) {
                let path = UIBezierPath()
                path.move(to: CGPoint(x: marginStart, y: y))
                path.addLine(to: CGPoint(x: pageWidth - marginEnd, y: y))
                UIColor.lightGray.setStroke()
                path.lineWidth = 1
                path.stroke()
            }

            func drawText(_ str: String, x: CGFloat, y: CGFloat, maxWidth: CGFloat? = nil, attrs: [NSAttributedString.Key: Any]) {
                let rect: CGRect
                if let maxWidth {
                    rect = CGRect(x: x, y: y, width: maxWidth, height: 18)
                } else {
                    rect = CGRect(x: x, y: y, width: contentWidth, height: 24)
                }
                (str as NSString).draw(in: rect, withAttributes: attrs)
            }

            context.beginPage()

            // Title & Summary
            drawText("Expense Tracker - Financial Report", x: marginStart, y: yPosition, attrs: titleAttrs)
            yPosition += 30

            let totalSpent = expenses.filter { $0.type == "EXPENSE" }.reduce(0.0) { $0 + $1.amount }
            let activeDebts = debtsDues.filter { !$0.isCleared && $0.type == "DEBT" }.reduce(0.0) { $0 + $1.amount }
            let activeDues = debtsDues.filter { !$0.isCleared && $0.type == "DUE" }.reduce(0.0) { $0 + $1.amount }
            let netDebtDue = activeDues - activeDebts
            let netStatus = netDebtDue >= 0
                ? "Net Receivable: \(CurrencyFormatterHelper.format(netDebtDue, currency: currency))"
                : "Net Payable: \(CurrencyFormatterHelper.format(-netDebtDue, currency: currency))"

            drawText("Transactions Spent: \(CurrencyFormatterHelper.format(totalSpent, currency: currency))", x: marginStart, y: yPosition, attrs: boldTextAttrs)
            yPosition += 15
            drawText("Total Active Debts (You Owe): \(CurrencyFormatterHelper.format(activeDebts, currency: currency))", x: marginStart, y: yPosition, attrs: textAttrs)
            yPosition += 15
            drawText("Total Active Receivables (Owed to You): \(CurrencyFormatterHelper.format(activeDues, currency: currency))", x: marginStart, y: yPosition, attrs: textAttrs)
            yPosition += 15
            drawText(netStatus, x: marginStart, y: yPosition, attrs: boldTextAttrs)
            yPosition += 30

            // Transaction Logs Section
            drawText("Transaction Logs", x: marginStart, y: yPosition, attrs: sectionAttrs)
            yPosition += 22

            let expColWidths: [CGFloat] = [contentWidth * 0.32, contentWidth * 0.20, contentWidth * 0.30, contentWidth * 0.18]
            let expStarts = expColWidths.reduce(into: [CGFloat]()) { acc, width in
                let prev = acc.last ?? marginStart
                if acc.isEmpty { acc.append(marginStart) }
                acc.append(prev + width)
            }
            let expHeaders = ["Date", "Category", "Description", "Amount"]

            func drawExpenseHeader() {
                drawLine(at: yPosition)
                yPosition += 6
                for (i, h) in expHeaders.enumerated() {
                    drawText(h, x: expStarts[i], y: yPosition, maxWidth: expColWidths[i] - 6, attrs: headerAttrs)
                }
                yPosition += 16
                drawLine(at: yPosition)
                yPosition += 8
            }

            drawExpenseHeader()

            for exp in expenses {
                if yPosition + 24 > pageHeight - marginBottom {
                    context.beginPage()
                    yPosition = marginTop
                    drawExpenseHeader()
                }
                let dateStr = sdf.string(from: DateMillisHelper.date(fromMillis: exp.date))
                let prefix = exp.type == "INCOME" ? "+" : (exp.type == "TRANSFER" ? "" : "-")
                let amtStr = "\(prefix)\(CurrencyFormatterHelper.format(exp.amount, currency: currency))"

                drawText(dateStr, x: expStarts[0], y: yPosition, maxWidth: expColWidths[0] - 6, attrs: textAttrs)
                drawText(exp.category, x: expStarts[1], y: yPosition, maxWidth: expColWidths[1] - 6, attrs: textAttrs)
                drawText(exp.description.isEmpty ? exp.category : exp.description, x: expStarts[2], y: yPosition, maxWidth: expColWidths[2] - 8, attrs: textAttrs)
                drawText(amtStr, x: expStarts[3], y: yPosition, maxWidth: expColWidths[3], attrs: textAttrs)
                yPosition += 20
            }

            // Debts & Receivables Page
            context.beginPage()
            yPosition = marginTop
            drawText("Debts & Receivables Logs", x: marginStart, y: yPosition, attrs: sectionAttrs)
            yPosition += 22

            let debtColWidths: [CGFloat] = [
                contentWidth * 0.18,
                contentWidth * 0.20,
                contentWidth * 0.12,
                contentWidth * 0.23,
                contentWidth * 0.15,
                contentWidth * 0.12
            ]
            let debtStarts = debtColWidths.reduce(into: [CGFloat]()) { acc, width in
                let prev = acc.last ?? marginStart
                if acc.isEmpty { acc.append(marginStart) }
                acc.append(prev + width)
            }
            let debtHeaders = ["Date", "Person", "Type", "Note", "Amount", "Status"]

            func drawDebtHeader() {
                drawLine(at: yPosition)
                yPosition += 6
                for (i, h) in debtHeaders.enumerated() {
                    drawText(h, x: debtStarts[i], y: yPosition, maxWidth: debtColWidths[i] - 4, attrs: headerAttrs)
                }
                yPosition += 16
                drawLine(at: yPosition)
                yPosition += 8
            }

            drawDebtHeader()

            for item in debtsDues {
                if yPosition + 24 > pageHeight - marginBottom {
                    context.beginPage()
                    yPosition = marginTop
                    drawDebtHeader()
                }
                let dateStr = shortSdf.string(from: DateMillisHelper.date(fromMillis: item.date))
                let amtStr = CurrencyFormatterHelper.format(item.amount, currency: currency)
                let status = item.isCleared ? "Settled" : "Pending"

                drawText(dateStr, x: debtStarts[0], y: yPosition, maxWidth: debtColWidths[0] - 4, attrs: textAttrs)
                drawText(item.personName, x: debtStarts[1], y: yPosition, maxWidth: debtColWidths[1] - 4, attrs: textAttrs)
                drawText(item.type, x: debtStarts[2], y: yPosition, maxWidth: debtColWidths[2] - 4, attrs: textAttrs)
                drawText(item.description, x: debtStarts[3], y: yPosition, maxWidth: debtColWidths[3] - 6, attrs: textAttrs)
                drawText(amtStr, x: debtStarts[4], y: yPosition, maxWidth: debtColWidths[4] - 4, attrs: textAttrs)
                drawText(status, x: debtStarts[5], y: yPosition, maxWidth: debtColWidths[5], attrs: textAttrs)
                yPosition += 20
            }
        }
        #else
        return Data()
        #endif
    }
}
