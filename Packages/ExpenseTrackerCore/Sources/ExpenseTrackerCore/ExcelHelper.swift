import Foundation

public enum ExcelCellValue {
    case string(String)
    case number(Double)
    case int(Int)
}

public enum ExcelHelper {
    public struct RawExpenseImport: Equatable, Sendable {
        public let amount: Double
        public let description: String
        public let category: String
        public let date: Int64
        public let type: String
        public let accountName: String
        public let toAccountName: String
        public let tags: String

        public init(
            amount: Double,
            description: String,
            category: String,
            date: Int64,
            type: String,
            accountName: String,
            toAccountName: String,
            tags: String
        ) {
            self.amount = amount
            self.description = description
            self.category = category
            self.date = date
            self.type = type
            self.accountName = accountName
            self.toAccountName = toAccountName
            self.tags = tags
        }
    }

    public struct RawPlannedImport: Equatable, Sendable {
        public let title: String
        public let amount: Double
        public let category: String
        public let type: String
        public let accountName: String
        public let startDate: Int64
        public let intervalType: String
        public let intervalN: Int
        public let oneTime: Bool
        public let nextDueDate: Int64
        public let isActive: Bool
        public let description: String

        public init(
            title: String,
            amount: Double,
            category: String,
            type: String,
            accountName: String,
            startDate: Int64,
            intervalType: String,
            intervalN: Int,
            oneTime: Bool,
            nextDueDate: Int64,
            isActive: Bool,
            description: String
        ) {
            self.title = title
            self.amount = amount
            self.category = category
            self.type = type
            self.accountName = accountName
            self.startDate = startDate
            self.intervalType = intervalType
            self.intervalN = intervalN
            self.oneTime = oneTime
            self.nextDueDate = nextDueDate
            self.isActive = isActive
            self.description = description
        }
    }

    public struct AppImportData: Equatable, Sendable {
        public let accounts: [Account]
        public let rawExpenses: [RawExpenseImport]
        public let debtsDues: [DebtDue]
        public let rawPlanned: [RawPlannedImport]

        public init(
            accounts: [Account],
            rawExpenses: [RawExpenseImport],
            debtsDues: [DebtDue],
            rawPlanned: [RawPlannedImport]
        ) {
            self.accounts = accounts
            self.rawExpenses = rawExpenses
            self.debtsDues = debtsDues
            self.rawPlanned = rawPlanned
        }
    }

    private static let exportDateFormatter: DateFormatter = {
        let df = DateFormatter()
        df.locale = Locale(identifier: "en_US_POSIX")
        df.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return df
    }()

    private static let dateFormats: [DateFormatter] = {
        let patterns = [
            "yyyy-MM-dd HH:mm:ss",
            "yyyy-MM-dd",
            "dd/MM/yyyy HH:mm:ss",
            "dd/MM/yyyy",
            "MM/dd/yyyy HH:mm:ss",
            "MM/dd/yyyy"
        ]
        return patterns.map { pattern in
            let df = DateFormatter()
            df.locale = Locale(identifier: "en_US_POSIX")
            df.dateFormat = pattern
            return df
        }
    }()

    // MARK: - Export XLSX

    public static func exportAllData(
        accounts: [Account],
        expenses: [Expense],
        debtsDues: [DebtDue],
        plannedTransactions: [PlannedTransaction]
    ) -> Data {
        let accountMap = Dictionary(uniqueKeysWithValues: accounts.map { ($0.id, $0.name) })

        // Sheet 1: Accounts
        var accountsRows: [[ExcelCellValue?]] = [
            [.string("Name"), .string("Balance"), .string("ColorHex"), .string("Icon"), .string("Currency"), .string("IncludeInBalance"), .string("DisplayOrder")]
        ]
        for acc in accounts {
            accountsRows.append([
                .string(acc.name),
                .number(acc.balance),
                .string(acc.colorHex),
                .string(acc.icon),
                .string(acc.currency),
                .string(acc.includeInBalance ? "True" : "False"),
                .int(acc.displayOrder)
            ])
        }

        // Sheet 2: Expenses
        var expensesRows: [[ExcelCellValue?]] = [
            [.string("Date"), .string("Category"), .string("Description"), .string("Amount"), .string("Type"), .string("Account"), .string("ToAccount"), .string("Tags")]
        ]
        for exp in expenses {
            expensesRows.append([
                .string(formatMillis(exp.date)),
                .string(exp.category),
                .string(exp.description),
                .number(exp.amount),
                .string(exp.type),
                .string(exp.accountId.flatMap { accountMap[$0] } ?? "Cash"),
                .string(exp.toAccountId.flatMap { accountMap[$0] } ?? ""),
                .string(exp.tags)
            ])
        }

        // Sheet 3: Debts & Receivables
        var debtsRows: [[ExcelCellValue?]] = [
            [.string("Date"), .string("Person"), .string("Type"), .string("Description"), .string("Amount"), .string("Due Date"), .string("Status")]
        ]
        for item in debtsDues {
            let dueDateStr = item.dueDate.map { formatMillis($0) } ?? "N/A"
            debtsRows.append([
                .string(formatMillis(item.date)),
                .string(item.personName),
                .string(item.type),
                .string(item.description),
                .number(item.amount),
                .string(dueDateStr),
                .string(item.isCleared ? "Settled" : "Pending")
            ])
        }

        // Sheet 4: Planned Transactions
        var plannedRows: [[ExcelCellValue?]] = [
            [.string("Title"), .string("Amount"), .string("Category"), .string("Type"), .string("Account"), .string("Start Date"), .string("Interval Type"), .string("Interval N"), .string("One Time"), .string("Next Due Date"), .string("Is Active"), .string("Description")]
        ]
        for p in plannedTransactions {
            plannedRows.append([
                .string(p.title),
                .number(p.amount),
                .string(p.category),
                .string(p.type),
                .string(accountMap[p.accountId] ?? "Cash"),
                .string(formatMillis(p.startDate)),
                .string(p.intervalType),
                .int(p.intervalN),
                .string(p.oneTime ? "Yes" : "No"),
                .string(formatMillis(p.nextDueDate)),
                .string(p.isActive ? "Yes" : "No"),
                .string(p.description)
            ])
        }

        let orderedSheets: [(String, [[ExcelCellValue?]])] = [
            ("Accounts", accountsRows),
            ("Expenses", expensesRows),
            ("Debts & Receivables", debtsRows),
            ("Planned Transactions", plannedRows)
        ]
        return writeXlsxWorkbook(sheets: orderedSheets)
    }

    public static func exportCSV(accounts: [Account], expenses: [Expense]) -> Data {
        let accountMap = Dictionary(uniqueKeysWithValues: accounts.map { ($0.id, $0.name) })
        var lines = ["Date,Category,Description,Amount,Type,Account,ToAccount,Tags"]
        for exp in expenses {
            let cols = [
                formatMillis(exp.date),
                exp.category,
                exp.description,
                String(format: "%.2f", exp.amount),
                exp.type,
                exp.accountId.flatMap { accountMap[$0] } ?? "Cash",
                exp.toAccountId.flatMap { accountMap[$0] } ?? "",
                exp.tags
            ].map(escapeCSV)
            lines.append(cols.joined(separator: ","))
        }
        return Data(lines.joined(separator: "\n").utf8)
    }

    private static func escapeCSV(_ value: String) -> String {
        if value.contains(",") || value.contains("\"") || value.contains("\n") {
            return "\"\(value.replacingOccurrences(of: "\"", with: "\"\""))\""
        }
        return value
    }

    private static func writeXlsxWorkbook(sheets: [(String, [[ExcelCellValue?]])]) -> Data {
        var entries: [ZipArchive.Entry] = []

        // 1. [Content_Types].xml
        var ct = """
        <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
        <Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
          <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
          <Default Extension="xml" ContentType="application/xml"/>
          <Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>
          <Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>
        """
        for idx in 1...sheets.count {
            ct += "\n  <Override PartName=\"/xl/worksheets/sheet\(idx).xml\" ContentType=\"application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml\"/>"
        }
        ct += "\n</Types>"
        entries.append(.init(name: "[Content_Types].xml", data: Data(ct.utf8)))

        // 2. _rels/.rels
        let rootRels = """
        <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
        <Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
          <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>
        </Relationships>
        """
        entries.append(.init(name: "_rels/.rels", data: Data(rootRels.utf8)))

        // 3. xl/_rels/workbook.xml.rels
        var wbRels = """
        <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
        <Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
        """
        for idx in 1...sheets.count {
            wbRels += "\n  <Relationship Id=\"rId\(idx)\" Type=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet\" Target=\"worksheets/sheet\(idx).xml\"/>"
        }
        wbRels += "\n  <Relationship Id=\"rId\(sheets.count + 1)\" Type=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles\" Target=\"styles.xml\"/>\n</Relationships>"
        entries.append(.init(name: "xl/_rels/workbook.xml.rels", data: Data(wbRels.utf8)))

        // 4. xl/workbook.xml
        var wb = """
        <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
        <workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">
          <sheets>
        """
        for (idx, (name, _)) in sheets.enumerated() {
            let sheetId = idx + 1
            wb += "\n    <sheet name=\"\(escapeXml(name))\" sheetId=\"\(sheetId)\" r:id=\"rId\(sheetId)\"/>"
        }
        wb += "\n  </sheets>\n</workbook>"
        entries.append(.init(name: "xl/workbook.xml", data: Data(wb.utf8)))

        // 5. xl/styles.xml
        let styles = """
        <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
        <styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">
          <fonts count="2">
            <font><sz val="11"/><name val="Calibri"/></font>
            <font><b/><sz val="11"/><name val="Calibri"/></font>
          </fonts>
          <fills count="2">
            <fill><patternFill patternType="none"/></fill>
            <fill><patternFill patternType="gray125"/></fill>
          </fills>
          <borders count="1">
            <border><left/><right/><top/><bottom/><diagonal/></border>
          </borders>
          <cellStyleXfs count="1">
            <xf numFmtId="0" fontId="0" fillId="0" borderId="0"/>
          </cellStyleXfs>
          <cellXfs count="2">
            <xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/>
            <xf numFmtId="0" fontId="1" fillId="0" borderId="0" xfId="0" applyFont="1"/>
          </cellXfs>
        </styleSheet>
        """
        entries.append(.init(name: "xl/styles.xml", data: Data(styles.utf8)))

        // 6. Worksheets
        for (idx, (_, rows)) in sheets.enumerated() {
            let sheetNum = idx + 1
            var xml = """
            <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
            <worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">
              <sheetData>
            """
            for (rIdx, row) in rows.enumerated() {
                let rowNum = rIdx + 1
                xml += "\n    <row r=\"\(rowNum)\">"
                let styleAttr = rowNum == 1 ? " s=\"1\"" : ""
                for (cIdx, cellOpt) in row.enumerated() {
                    guard let cell = cellOpt else { continue }
                    let cellRef = "\(columnLetter(cIdx))\(rowNum)"
                    switch cell {
                    case .number(let num):
                        xml += "\n      <c r=\"\(cellRef)\"\(styleAttr)><v>\(num)</v></c>"
                    case .int(let intVal):
                        xml += "\n      <c r=\"\(cellRef)\"\(styleAttr)><v>\(intVal)</v></c>"
                    case .string(let str):
                        xml += "\n      <c r=\"\(cellRef)\" t=\"inlineStr\"\(styleAttr)><is><t>\(escapeXml(str))</t></is></c>"
                    }
                }
                xml += "\n    </row>"
            }
            xml += "\n  </sheetData>\n</worksheet>"
            entries.append(.init(name: "xl/worksheets/sheet\(sheetNum).xml", data: Data(xml.utf8)))
        }

        return ZipArchive.createArchive(entries: entries)
    }

    // MARK: - Import XLSX / CSV

    public static func importAllData(data: Data) -> AppImportData {
        guard !data.isEmpty else {
            return AppImportData(accounts: [], rawExpenses: [], debtsDues: [], rawPlanned: [])
        }

        let isZip = data.count >= 4 && data[0] == 0x50 && data[1] == 0x4B && data[2] == 0x03 && data[3] == 0x04
        let parsedSheets: [(String, [[String]])]
        if isZip {
            parsedSheets = parseXlsx(data: data)
        } else {
            let text = String(data: data, encoding: .utf8) ?? ""
            parsedSheets = [("Expenses", parseCsv(text: text))]
        }

        var accounts: [Account] = []
        var rawExpenses: [RawExpenseImport] = []
        var debtsDues: [DebtDue] = []
        var rawPlanned: [RawPlannedImport] = []

        let hasMultipleSheets = parsedSheets.count > 1

        let accountsRows = findSheetRows(in: parsedSheets, keywords: ["accounts", "account"])
        let expensesRows = findSheetRows(in: parsedSheets, keywords: ["expenses", "expense", "transactions", "transaction", "logs"])
            ?? (!hasMultipleSheets ? parsedSheets.first?.1 : nil)
        let debtsRows = findSheetRows(in: parsedSheets, keywords: ["debts & receivables", "debts", "dues", "debt", "due", "receivables"])
        let plannedRows = findSheetRows(in: parsedSheets, keywords: ["planned transactions", "planned", "scheduled", "subscriptions"])

        if let accountsRows, !accountsRows.isEmpty {
            let header = accountsRows[0]
            var nameIdx = -1, balIdx = -1, colorIdx = -1, iconIdx = -1, currIdx = -1, incIdx = -1, orderIdx = -1
            for (i, cell) in header.enumerated() {
                switch cell.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() {
                case "name": nameIdx = i
                case "balance": balIdx = i
                case "colorhex", "color": colorIdx = i
                case "icon": iconIdx = i
                case "currency": currIdx = i
                case "includeinbalance": incIdx = i
                case "displayorder", "order": orderIdx = i
                default: break
                }
            }
            if nameIdx == -1 { nameIdx = 0 }
            if balIdx == -1 { balIdx = 1 }
            if colorIdx == -1 { colorIdx = 2 }
            if iconIdx == -1 { iconIdx = 3 }

            for r in 1..<accountsRows.count {
                let row = accountsRows[r]
                if row.allSatisfy({ $0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) { continue }
                let name = cell(row, nameIdx).trimmingCharacters(in: .whitespacesAndNewlines)
                if name.isEmpty { continue }
                let balance = Double(cell(row, balIdx).trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0.0
                let rawColor = cell(row, colorIdx).trimmingCharacters(in: .whitespacesAndNewlines)
                let rawIcon = cell(row, iconIdx).trimmingCharacters(in: .whitespacesAndNewlines)
                let rawCurr = currIdx != -1 ? cell(row, currIdx).trimmingCharacters(in: .whitespacesAndNewlines) : "৳"
                let incVal = incIdx != -1 ? cell(row, incIdx).trimmingCharacters(in: .whitespacesAndNewlines).lowercased() : "true"
                let includeInBalance = ["true", "1", "1.0", "yes"].contains(incVal)
                let displayOrder = orderIdx != -1 ? Int(Double(cell(row, orderIdx).trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0) : 0

                accounts.append(Account(
                    name: name,
                    balance: balance,
                    colorHex: rawColor.isEmpty ? "#EA3B35" : rawColor,
                    icon: rawIcon.isEmpty ? "wallet" : rawIcon,
                    currency: rawCurr.isEmpty ? "৳" : rawCurr,
                    includeInBalance: includeInBalance,
                    displayOrder: displayOrder
                ))
            }
        }

        if let expensesRows, !expensesRows.isEmpty {
            let header = expensesRows[0]
            var dateIdx = -1, catIdx = -1, descIdx = -1, amtIdx = -1, typeIdx = -1, accIdx = -1, toAccIdx = -1, tagsIdx = -1
            for (i, cell) in header.enumerated() {
                switch cell.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() {
                case "date": dateIdx = i
                case "category": catIdx = i
                case "description", "note", "title": descIdx = i
                case "amount": amtIdx = i
                case "type": typeIdx = i
                case "account", "fromaccount": accIdx = i
                case "toaccount": toAccIdx = i
                case "tags", "tag": tagsIdx = i
                default: break
                }
            }
            if dateIdx == -1 { dateIdx = 0 }
            if catIdx == -1 { catIdx = 1 }
            if descIdx == -1 { descIdx = 2 }
            if amtIdx == -1 { amtIdx = 3 }

            for r in 1..<expensesRows.count {
                let row = expensesRows[r]
                if row.allSatisfy({ $0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) { continue }
                let amount = Double(cell(row, amtIdx).trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0.0
                if amount <= 0.0 { continue }

                let dateMs = parseDateCell(cell(row, dateIdx))
                let category = cell(row, catIdx).trimmingCharacters(in: .whitespacesAndNewlines)
                let description = cell(row, descIdx).trimmingCharacters(in: .whitespacesAndNewlines)
                let rawType = typeIdx != -1 ? cell(row, typeIdx).trimmingCharacters(in: .whitespacesAndNewlines).uppercased() : "EXPENSE"
                let type = ["INCOME", "EXPENSE", "TRANSFER"].contains(rawType) ? rawType : "EXPENSE"
                let accountName = accIdx != -1 ? cell(row, accIdx).trimmingCharacters(in: .whitespacesAndNewlines) : "Cash"
                let toAccountName = toAccIdx != -1 ? cell(row, toAccIdx).trimmingCharacters(in: .whitespacesAndNewlines) : ""
                let tags = tagsIdx != -1 ? cell(row, tagsIdx).trimmingCharacters(in: .whitespacesAndNewlines) : ""

                rawExpenses.append(RawExpenseImport(
                    amount: amount,
                    description: description.isEmpty ? "Imported Transaction" : description,
                    category: category.isEmpty ? "Other" : category,
                    date: dateMs,
                    type: type,
                    accountName: accountName.isEmpty ? "Cash" : accountName,
                    toAccountName: toAccountName,
                    tags: tags
                ))
            }
        }

        if let debtsRows, !debtsRows.isEmpty {
            let header = debtsRows[0]
            var dateIdx = -1, personIdx = -1, typeIdx = -1, descIdx = -1, amtIdx = -1, dueIdx = -1, statusIdx = -1
            for (i, cell) in header.enumerated() {
                switch cell.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() {
                case "date": dateIdx = i
                case "person", "personname", "name": personIdx = i
                case "type": typeIdx = i
                case "description", "note": descIdx = i
                case "amount": amtIdx = i
                case "due date", "duedate": dueIdx = i
                case "status": statusIdx = i
                default: break
                }
            }
            if dateIdx == -1 { dateIdx = 0 }
            if personIdx == -1 { personIdx = 1 }
            if typeIdx == -1 { typeIdx = 2 }
            if descIdx == -1 { descIdx = 3 }
            if amtIdx == -1 { amtIdx = 4 }

            for r in 1..<debtsRows.count {
                let row = debtsRows[r]
                if row.allSatisfy({ $0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) { continue }
                let personName = cell(row, personIdx).trimmingCharacters(in: .whitespacesAndNewlines)
                if personName.isEmpty { continue }
                let amount = Double(cell(row, amtIdx).trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0.0
                if amount <= 0.0 { continue }

                let dateMs = parseDateCell(cell(row, dateIdx))
                let description = cell(row, descIdx).trimmingCharacters(in: .whitespacesAndNewlines)
                let rawType = cell(row, typeIdx).trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
                let type = (rawType == "DUE" || rawType == "DEBT") ? rawType : "DEBT"
                let dueStr = dueIdx != -1 ? cell(row, dueIdx).trimmingCharacters(in: .whitespacesAndNewlines) : ""
                let dueMs = (!dueStr.isEmpty && dueStr.uppercased() != "N/A") ? parseDateCell(dueStr) : nil
                let statusStr = statusIdx != -1 ? cell(row, statusIdx).trimmingCharacters(in: .whitespacesAndNewlines).lowercased() : ""
                let isCleared = ["settled", "cleared", "true", "1"].contains(statusStr)

                debtsDues.append(DebtDue(
                    personName: personName,
                    amount: amount,
                    description: description,
                    date: dateMs,
                    dueDate: dueMs,
                    type: type,
                    isCleared: isCleared
                ))
            }
        }

        if let plannedRows, !plannedRows.isEmpty {
            let header = plannedRows[0]
            var titleIdx = -1, amtIdx = -1, catIdx = -1, typeIdx = -1, accIdx = -1, startIdx = -1, intTypeIdx = -1, intNIdx = -1, oneTimeIdx = -1, nextDueIdx = -1, activeIdx = -1, descIdx = -1
            for (i, cell) in header.enumerated() {
                switch cell.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() {
                case "title", "name": titleIdx = i
                case "amount": amtIdx = i
                case "category": catIdx = i
                case "type": typeIdx = i
                case "account": accIdx = i
                case "start date", "startdate": startIdx = i
                case "interval type", "intervaltype": intTypeIdx = i
                case "interval n", "intervaln": intNIdx = i
                case "one time", "onetime": oneTimeIdx = i
                case "next due date", "nextduedate": nextDueIdx = i
                case "is active", "isactive", "active": activeIdx = i
                case "description", "note": descIdx = i
                default: break
                }
            }
            if titleIdx == -1 { titleIdx = 0 }
            if amtIdx == -1 { amtIdx = 1 }
            if catIdx == -1 { catIdx = 2 }

            for r in 1..<plannedRows.count {
                let row = plannedRows[r]
                if row.allSatisfy({ $0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) { continue }
                let title = cell(row, titleIdx).trimmingCharacters(in: .whitespacesAndNewlines)
                if title.isEmpty { continue }
                let amount = Double(cell(row, amtIdx).trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0.0
                if amount <= 0.0 { continue }

                let category = cell(row, catIdx).trimmingCharacters(in: .whitespacesAndNewlines)
                let rawType = typeIdx != -1 ? cell(row, typeIdx).trimmingCharacters(in: .whitespacesAndNewlines).uppercased() : "EXPENSE"
                let type = (rawType == "INCOME" || rawType == "EXPENSE") ? rawType : "EXPENSE"
                let accountName = accIdx != -1 ? cell(row, accIdx).trimmingCharacters(in: .whitespacesAndNewlines) : "Cash"
                let startDateMs = startIdx != -1 ? parseDateCell(cell(row, startIdx)) : DateMillisHelper.nowMillis()
                let intervalType = intTypeIdx != -1 ? cell(row, intTypeIdx).trimmingCharacters(in: .whitespacesAndNewlines).uppercased() : "MONTH"
                let intervalN = intNIdx != -1 ? Int(Double(cell(row, intNIdx).trimmingCharacters(in: .whitespacesAndNewlines)) ?? 1) : 1
                let oneTimeVal = oneTimeIdx != -1 ? cell(row, oneTimeIdx).trimmingCharacters(in: .whitespacesAndNewlines).lowercased() : "false"
                let oneTime = ["true", "yes", "1"].contains(oneTimeVal)
                let nextDueDateMs = nextDueIdx != -1 ? parseDateCell(cell(row, nextDueIdx)) : startDateMs
                let activeVal = activeIdx != -1 ? cell(row, activeIdx).trimmingCharacters(in: .whitespacesAndNewlines).lowercased() : "true"
                let isActive = ["true", "yes", "1"].contains(activeVal)
                let description = descIdx != -1 ? cell(row, descIdx).trimmingCharacters(in: .whitespacesAndNewlines) : ""

                rawPlanned.append(RawPlannedImport(
                    title: title,
                    amount: amount,
                    category: category.isEmpty ? "Other" : category,
                    type: type,
                    accountName: accountName.isEmpty ? "Cash" : accountName,
                    startDate: startDateMs,
                    intervalType: intervalType.isEmpty ? "MONTH" : intervalType,
                    intervalN: max(1, intervalN),
                    oneTime: oneTime,
                    nextDueDate: nextDueDateMs,
                    isActive: isActive,
                    description: description
                ))
            }
        }

        return AppImportData(accounts: accounts, rawExpenses: rawExpenses, debtsDues: debtsDues, rawPlanned: rawPlanned)
    }

    // MARK: - XLSX XML Parsing

    private static func parseXlsx(data: Data) -> [(String, [[String]])] {
        let entries = ZipArchive.readArchive(data: data)

        var sharedStrings: [String] = []
        if let ssData = entries["xl/sharedStrings.xml"] {
            let delegate = SharedStringsParserDelegate()
            let parser = XMLParser(data: ssData)
            parser.delegate = delegate
            parser.parse()
            sharedStrings = delegate.strings
        }

        var relsMap: [String: String] = [:]
        if let relsData = entries["xl/_rels/workbook.xml.rels"] {
            let delegate = RelsParserDelegate()
            let parser = XMLParser(data: relsData)
            parser.delegate = delegate
            parser.parse()
            relsMap = delegate.relsMap
        }

        var sheetTargets: [(String, String)] = []
        if let wbData = entries["xl/workbook.xml"] {
            let delegate = WorkbookParserDelegate(relsMap: relsMap)
            let parser = XMLParser(data: wbData)
            parser.delegate = delegate
            parser.parse()
            sheetTargets = delegate.sheets
        }

        if sheetTargets.isEmpty {
            for key in entries.keys.sorted() where key.hasPrefix("xl/worksheets/sheet") && key.hasSuffix(".xml") {
                sheetTargets.append(("Sheet", key))
            }
        }

        var result: [(String, [[String]])] = []
        for (sheetName, entryPath) in sheetTargets {
            let normalized = entryPath.replacingOccurrences(of: "\\", with: "/")
            let sheetData = entries[normalized]
                ?? entries[normalized.hasPrefix("xl/") ? String(normalized.dropFirst(3)) : normalized]
                ?? entries["xl/\(normalized)"]
            if let sheetData {
                let delegate = WorksheetParserDelegate(sharedStrings: sharedStrings)
                let parser = XMLParser(data: sheetData)
                parser.delegate = delegate
                parser.parse()
                result.append((sheetName, delegate.rows))
            }
        }

        return result
    }

    private static func parseCsv(text: String) -> [[String]] {
        var rows: [[String]] = []
        for line in text.components(separatedBy: .newlines) {
            if line.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { continue }
            let delimiter: Character = (line.contains("\t") && !line.contains(",")) ? "\t" : ","
            var cells: [String] = []
            var current = ""
            var inQuotes = false
            let chars = Array(line)
            var i = 0
            while i < chars.count {
                let ch = chars[i]
                if ch == "\"" {
                    if inQuotes && i + 1 < chars.count && chars[i + 1] == "\"" {
                        current.append("\"")
                        i += 1
                    } else {
                        inQuotes.toggle()
                    }
                } else if !inQuotes && ch == delimiter {
                    cells.append(current.trimmingCharacters(in: .whitespacesAndNewlines))
                    current = ""
                } else {
                    current.append(ch)
                }
                i += 1
            }
            cells.append(current.trimmingCharacters(in: .whitespacesAndNewlines))
            rows.append(cells)
        }
        return rows
    }

    private static func findSheetRows(in sheets: [(String, [[String]])], keywords: [String]) -> [[String]]? {
        for (name, rows) in sheets {
            let lower = name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            if keywords.contains(where: { lower == $0 || lower.contains($0) }) {
                return rows
            }
        }
        return nil
    }

    private static func cell(_ row: [String], _ index: Int) -> String {
        (index >= 0 && index < row.count) ? row[index] : ""
    }

    private static func formatMillis(_ millis: Int64) -> String {
        exportDateFormatter.string(from: DateMillisHelper.date(fromMillis: millis))
    }

    private static func parseDateCell(_ raw: String) -> Int64 {
        let str = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if str.isEmpty { return DateMillisHelper.nowMillis() }

        if let val = Int64(str) {
            if val > 1_000_000_000_000 { return val }
            if val > 1_000_000_000 { return val * 1000 }
        }

        if let num = Double(str), num >= 1000.0 && num <= 100_000.0 {
            let millis = Int64((num - 25569.0) * 86_400_000.0)
            if millis > 0 { return millis }
        }

        for df in dateFormats {
            if let date = df.date(from: str) {
                return DateMillisHelper.millis(fromDate: date)
            }
        }

        return DateMillisHelper.nowMillis()
    }

    private static func columnLetter(_ colIndex: Int) -> String {
        var c = colIndex
        var chars: [Character] = []
        while c >= 0 {
            let scalar = UnicodeScalar(65 + (c % 26))!
            chars.append(Character(scalar))
            c = (c / 26) - 1
        }
        return String(chars.reversed())
    }

    fileprivate static func columnIndex(cellRef: String) -> Int {
        var col = 0
        for ch in cellRef.unicodeScalars {
            if ch.value >= 65 && ch.value <= 90 {
                col = col * 26 + Int(ch.value - 64)
            } else if ch.value >= 97 && ch.value <= 122 {
                col = col * 26 + Int(ch.value - 96)
            } else {
                break
            }
        }
        return max(0, col - 1)
    }

    private static func escapeXml(_ input: String) -> String {
        var out = ""
        out.reserveCapacity(input.count + 16)
        for ch in input {
            switch ch {
            case "&": out += "&amp;"
            case "<": out += "&lt;"
            case ">": out += "&gt;"
            case "\"": out += "&quot;"
            case "'": out += "&apos;"
            default:
                if let scalar = ch.unicodeScalars.first, scalar.value >= 32 || ch == "\t" || ch == "\n" || ch == "\r" {
                    out.append(ch)
                }
            }
        }
        return out
    }
}

private final class SharedStringsParserDelegate: NSObject, XMLParserDelegate {
    var strings: [String] = []
    private var inT = false
    private var current = ""

    func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?, qualifiedName qName: String?, attributes attributeDict: [String: String]) {
        let tag = (qName ?? elementName).lowercased()
        if tag == "si" || tag.hasSuffix(":si") {
            current = ""
        } else if tag == "t" || tag.hasSuffix(":t") {
            inT = true
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        if inT { current += string }
    }

    func parser(_ parser: XMLParser, didEndElement elementName: String, namespaceURI: String?, qualifiedName qName: String?) {
        let tag = (qName ?? elementName).lowercased()
        if tag == "t" || tag.hasSuffix(":t") {
            inT = false
        } else if tag == "si" || tag.hasSuffix(":si") {
            strings.append(current)
        }
    }
}

private final class RelsParserDelegate: NSObject, XMLParserDelegate {
    var relsMap: [String: String] = [:]

    func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?, qualifiedName qName: String?, attributes attributeDict: [String: String]) {
        if elementName.lowercased() == "relationship" {
            let id = attributeDict["Id"] ?? attributeDict["id"]
            let target = attributeDict["Target"] ?? attributeDict["target"]
            if let id, let target {
                relsMap[id] = target
            }
        }
    }
}

private final class WorkbookParserDelegate: NSObject, XMLParserDelegate {
    let relsMap: [String: String]
    var sheets: [(String, String)] = []
    private var sheetIndex = 1

    init(relsMap: [String: String]) {
        self.relsMap = relsMap
    }

    func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?, qualifiedName qName: String?, attributes attributeDict: [String: String]) {
        if elementName.lowercased() == "sheet" {
            let name = attributeDict["name"] ?? "Sheet\(sheetIndex)"
            let rId = attributeDict["r:id"] ?? attributeDict["id"]
            let target: String
            if let rId, let relTarget = relsMap[rId] {
                target = relTarget.hasPrefix("/") ? String(relTarget.dropFirst()) : "xl/\(relTarget)"
            } else {
                target = "xl/worksheets/sheet\(sheetIndex).xml"
            }
            sheets.append((name, target))
            sheetIndex += 1
        }
    }
}

private final class WorksheetParserDelegate: NSObject, XMLParserDelegate {
    let sharedStrings: [String]
    var rows: [[String]] = []

    private var currentRowMap: [Int: String] = [:]
    private var currentCellRef = ""
    private var currentCellType = ""
    private var inValue = false
    private var inInlineText = false
    private var currentText = ""

    init(sharedStrings: [String]) {
        self.sharedStrings = sharedStrings
    }

    func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?, qualifiedName qName: String?, attributes attributeDict: [String: String]) {
        let tag = elementName.lowercased()
        switch tag {
        case "row":
            currentRowMap = [:]
        case "c":
            currentCellRef = attributeDict["r"] ?? ""
            currentCellType = attributeDict["t"] ?? ""
            currentText = ""
        case "v":
            inValue = true
        case "t":
            inInlineText = true
        default:
            break
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        if inValue || inInlineText {
            currentText += string
        }
    }

    func parser(_ parser: XMLParser, didEndElement elementName: String, namespaceURI: String?, qualifiedName qName: String?) {
        let tag = elementName.lowercased()
        switch tag {
        case "v":
            inValue = false
        case "t":
            inInlineText = false
        case "c":
            let resolved: String
            switch currentCellType {
            case "s":
                if let idx = Int(currentText.trimmingCharacters(in: .whitespacesAndNewlines)),
                   idx >= 0, idx < sharedStrings.count {
                    resolved = sharedStrings[idx]
                } else {
                    resolved = currentText
                }
            case "b":
                resolved = currentText.trimmingCharacters(in: .whitespacesAndNewlines) == "1" ? "True" : "False"
            default:
                resolved = currentText
            }
            let colIdx = currentCellRef.isEmpty ? currentRowMap.count : ExcelHelper.columnIndex(cellRef: currentCellRef)
            currentRowMap[colIdx] = resolved
        case "row":
            if !currentRowMap.isEmpty {
                let maxCol = currentRowMap.keys.max() ?? -1
                var list: [String] = []
                list.reserveCapacity(maxCol + 1)
                for c in 0...maxCol {
                    list.append(currentRowMap[c] ?? "")
                }
                rows.append(list)
            }
        default:
            break
        }
    }
}
