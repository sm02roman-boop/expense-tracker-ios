import SwiftUI
import ExpenseTrackerCore

public struct CategoryVisualStyle {
    public let systemImage: String
    public let tint: Color
}

public enum CategoryStyleHelper {
    public static func style(for category: String, palette: AppThemePalette) -> CategoryVisualStyle {
        let clean = category.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let icon: String
        switch clean {
        case "food": icon = "fork.knife"
        case "shopping": icon = "bag.fill"
        case "bills": icon = "doc.text.fill"
        case "other": icon = "plus.circle"
        case "travel", "transport", "car": icon = "car.fill"
        case "entertainment", "games", "movies": icon = "gamecontroller.fill"
        case "medical", "health", "doctor": icon = "cross.case.fill"
        case "education", "school", "books": icon = "graduationcap.fill"
        case "salary", "income", "freelance", "tuition": icon = "banknote.fill"
        case "investment": icon = "chart.line.uptrend.xyaxis"
        case "transfer": icon = "arrow.left.arrow.right"
        case "debt repayment", "debt lent": icon = "arrow.up.right.circle.fill"
        default:
            let fallback = [
                "square.grid.2x2.fill",
                "bag.circle.fill",
                "ticket.fill",
                "bookmark.fill",
                "briefcase.fill",
                "sparkles",
                "creditcard.fill"
            ]
            let hash = abs(category.utf8.reduce(0) { ($0 &* 31) &+ Int($1) })
            icon = fallback[hash % fallback.count]
        }

        let isIncome = ["salary", "income", "freelance", "tuition", "investment", "gift", "debt received"].contains(clean)
        if isIncome {
            return CategoryVisualStyle(systemImage: icon, tint: AppThemePalette.incomeGreen)
        }
        let tints = [AppThemePalette.primaryAccent, palette.textPrimary, palette.textSecondary]
        let hash = abs(category.utf8.reduce(0) { ($0 &* 31) &+ Int($1) })
        return CategoryVisualStyle(systemImage: icon, tint: tints[hash % tints.count])
    }
}

public enum AccountIconHelper {
    public static func systemImage(for iconName: String) -> String {
        let base = iconName.split(separator: ":").first.map(String.init) ?? iconName
        if base == "wallet" { return "wallet.pass.fill" }
        if base == "bank" { return "building.columns.fill" }
        if base.hasPrefix("mobile_") { return "iphone" }
        if base.hasPrefix("card_") { return "creditcard.fill" }
        if base.hasPrefix("savings_") { return "banknote.fill" }
        return "wallet.pass.fill"
    }

    public static func subtypeDisplayLabel(for icon: String) -> String {
        let parts = icon.split(separator: ":", maxSplits: 1).map(String.init)
        let base = parts.first ?? ""
        let bankName = parts.count > 1 ? parts[1] : ""

        let label: String
        if base == "mobile_bkash" { label = "bKash" }
        else if base == "mobile_nagad" { label = "Nagad" }
        else if base == "mobile_rocket" { label = "Rocket" }
        else if base == "card_visa" { label = "Visa" }
        else if base == "card_mastercard" { label = "Mastercard" }
        else if base == "card_amex" { label = "Amex" }
        else if base == "savings_fd" { label = "Fixed Deposit" }
        else if base == "savings_pf" { label = "Provident Fund" }
        else if base == "savings_pension" { label = "Pension" }
        else if base == "savings_mf" { label = "Mutual Fund" }
        else if base.hasPrefix("mobile_") { label = "Mobile Banking" }
        else if base.hasPrefix("card_") { label = "Card" }
        else if base.hasPrefix("savings_") { label = "Savings" }
        else if base == "bank" { label = "Bank" }
        else { label = "" }

        if !bankName.isEmpty {
            return label.isEmpty ? bankName : "\(label) (\(bankName))"
        }
        return label
    }

    public static func parseIconString(_ icon: String) -> (type: String, subtype: String, bankName: String) {
        let parts = icon.split(separator: ":", maxSplits: 1).map(String.init)
        let base = parts.first ?? "wallet"
        let bankName = parts.count > 1 ? parts[1] : ""

        if base == "wallet" { return ("wallet", "standard", bankName) }
        if base == "bank" { return ("bank", "standard", bankName) }
        if base.hasPrefix("mobile_") { return ("bank", String(base.dropFirst("mobile_".count)), bankName) }
        if base.hasPrefix("card_") { return ("card", String(base.dropFirst("card_".count)), bankName) }
        if base.hasPrefix("savings_") { return ("savings", String(base.dropFirst("savings_".count)), bankName) }
        return ("wallet", "standard", bankName)
    }

    public static func buildIconString(type: String, subtype: String, bankName: String) -> String {
        let cleanBank = bankName.trimmingCharacters(in: .whitespacesAndNewlines)
        switch type {
        case "bank":
            if subtype == "standard" {
                return cleanBank.isEmpty ? "bank" : "bank:\(cleanBank)"
            } else {
                return "mobile_\(subtype)"
            }
        case "card":
            let net = subtype == "standard" ? "visa" : subtype
            return cleanBank.isEmpty ? "card_\(net)" : "card_\(net):\(cleanBank)"
        case "savings":
            let scheme = subtype == "standard" ? "fd" : subtype
            return "savings_\(scheme)"
        default:
            return "wallet"
        }
    }
}
