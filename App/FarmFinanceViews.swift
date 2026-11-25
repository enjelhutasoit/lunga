import SwiftUI
import Charts
import CoreImage
import CoreImage.CIFilterBuiltins
import UIKit
import VisionKit
import AVFoundation
import Observation
import UniformTypeIdentifiers
import UserNotifications

struct FarmCostsView: View {
    @Environment(\.demoLanguage) private var language
    @Environment(FarmStore.self) private var store
    let farmID: UUID
    @State private var kind: FarmCostKind?
    @State private var filter: FarmCostKind?
    private var records: [FarmCost] {
        store.herd.costs.filter { $0.farmID == farmID && (filter == nil || $0.kind == filter) }
            .sorted {
                if $0.date != $1.date { return $0.date > $1.date }
                return $0.id.uuidString < $1.id.uuidString
            }
    }
    var body: some View {
        List {
            Section("Add record") {
                ForEach(FarmCostKind.allCases) { item in
                    Button { kind = item } label: { Label(item.rawValue, systemImage: "plus.circle") }
                }
            }
            Section(language.text("History", "Historia")) {
                Picker(language.text("Type", "Aina"), selection: $filter) {
                    Text("All costs").tag(nil as FarmCostKind?)
                    ForEach(FarmCostKind.allCases) { item in Text(item.rawValue).tag(Optional(item)) }
                }
                if records.isEmpty { Text("No cost records").foregroundStyle(.secondary) }
                ForEach(records) { cost in
                    VStack(alignment: .leading, spacing: 6) {
                        Text(cost.description).font(.headline)
                        LabeledContent(cost.kind.rawValue, value: cost.amountTZS.formatted() + " TZS")
                        Text(cost.date, style: .date).font(.caption).foregroundStyle(.secondary)
                        if let supplier = cost.supplier { LabeledContent("Supplier", value: supplier) }
                        if let notes = cost.notes { Text(notes).font(.caption).foregroundStyle(.secondary) }
                    }.font(.subheadline).padding(.vertical, 4)
                }
            }
        }.scrollContentBackground(.hidden).background(Palette.background).navigationTitle(language.text("Farm costs", "Gharama za shamba")).navigationBarTitleDisplayMode(.inline).toolbar(.visible, for: .navigationBar)
            .sheet(item: $kind) { item in NavigationStack { FarmCostForm(farmID: farmID, kind: item) } }
    }
}

struct FarmCostForm: View {
    @Environment(\.demoLanguage) private var language
    @Environment(FarmStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let farmID: UUID
    let kind: FarmCostKind
    @State private var date = Date.now
    @State private var description = ""
    @State private var amount = ""
    @State private var supplier = ""
    @State private var notes = ""
    @State private var error: String?
    var body: some View {
        Form {
            Section(kind.rawValue) {
                LabeledContent(language.text("Farm", "Shamba"), value: store.herd.farm(id: farmID)?.name ?? "Unknown farm")
                DatePicker(language.text("Date", "Tarehe"), selection: $date, in: ...Date.now, displayedComponents: .date)
                TextField(language.text("Description", "Maelezo"), text: $description)
                TextField("Cost (whole TZS)", text: $amount).keyboardType(.numberPad)
                TextField("Supplier (optional)", text: $supplier)
                TextField(language.text("Notes (optional)", "Maelezo (si lazima)"), text: $notes, axis: .vertical).lineLimit(2...4)
            }
            if let error { Text(error).foregroundStyle(.red) }
            Section { Text("Record a purchase once. Use other expense only for separate costs; do not enter the same cost in both categories. No payment is processed.").font(.caption).foregroundStyle(.secondary) }
        }.scrollContentBackground(.hidden).background(Palette.background).navigationTitle("Record " + kind.rawValue.lowercased()).navigationBarTitleDisplayMode(.inline).toolbar(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(language.text("Cancel", "Ghairi")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button(language.text("Save", "Hifadhi"), action: save).fontWeight(.semibold) }
            }
    }
    private func save() {
        do {
            guard let value = Int64(amount.trimmingCharacters(in: .whitespacesAndNewlines)) else { throw FarmError.invalidFarmCost }
            try store.recordCost(FarmCost(farmID: farmID, date: date, kind: kind, description: description, amountTZS: value, supplier: supplier, notes: notes))
            dismiss()
        } catch { self.error = error.localizedDescription }
    }
}

struct FarmFinanceView: View {
    @Environment(\.demoLanguage) private var language
    @Environment(FarmStore.self) private var store
    let farmID: UUID
    @State private var start = Calendar.current.date(from: Calendar.current.dateComponents([.year, .month], from: .now)) ?? .now
    @State private var end = Date.now
    @State private var document: FarmReportDocument?
    @State private var exporting = false
    @State private var error: String?
    private var report: FarmFinancialReport? {
        try? store.herd.financialReport(farmID: farmID, start: start, end: end)
    }
    var body: some View {
        List {
            Section("Report period (inclusive)") {
                DatePicker("From", selection: $start, in: ...Date.now, displayedComponents: .date)
                DatePicker("To", selection: $end, in: ...Date.now, displayedComponents: .date)
            }
            if let report {
                Section("Recorded totals (TZS)") {
                    LabeledContent("Animal sales", value: report.sales.formatted())
                    LabeledContent(language.text("Purchases", "Manunuzi"), value: report.purchases.formatted())
                    LabeledContent(language.text("Other expenses", "Gharama nyingine"), value: report.expenses.formatted())
                    LabeledContent(language.text("Total costs", "Jumla ya gharama"), value: report.totalCosts.formatted())
                    LabeledContent("Recorded balance", value: report.recordedBalance.formatted()).fontWeight(.semibold)
                }
                Section(language.text("Transactions", "Miamala")) {
                    if report.entries.isEmpty { Text(language.text("No transactions in this period", "Hakuna miamala katika kipindi hiki")).foregroundStyle(.secondary) }
                    ForEach(report.entries) { entry in
                        VStack(alignment: .leading, spacing: 5) {
                            Text(entry.description).font(.headline)
                            LabeledContent(entry.kind.rawValue, value: entry.amountTZS.formatted() + " TZS")
                            Text(entry.date, style: .date).font(.caption).foregroundStyle(.secondary)
                        }.font(.subheadline)
                    }
                }
                Section {
                    Button { prepareExport(report) } label: { Label(language.text("Export PDF report", "Hamisha ripoti ya PDF"), systemImage: "doc.richtext") }
                }
            } else {
                Text("Choose a valid report period.").foregroundStyle(.secondary)
            }
            Section { Text("Recorded balance is sales minus purchases and other expenses, not accounting profit. Only explicitly entered costs are included; veterinary costs entered on health records are not automatically imported.").font(.caption).foregroundStyle(.secondary) }
            if let error { Text(error).foregroundStyle(.red) }
        }.scrollContentBackground(.hidden).background(Palette.background).navigationTitle(language.text("Financial summary", "Muhtasari wa fedha")).navigationBarTitleDisplayMode(.inline).toolbar(.visible, for: .navigationBar)
            .fileExporter(isPresented: $exporting, document: document, contentType: .pdf, defaultFilename: "PigFarm-financial-report") { result in
                if case let .failure(failure) = result { error = failure.localizedDescription }
            }
    }
    private func prepareExport(_ report: FarmFinancialReport) {
        error = nil
        document = FarmReportDocument(data: FarmReportPDF.render(farmName: store.herd.farm(id: farmID)?.name ?? "Farm", report: report))
        exporting = true
    }
}

struct FarmReportDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.pdf] }
    var data: Data
    init(data: Data) { self.data = data }
    init(configuration: ReadConfiguration) throws {
        guard let bytes = configuration.file.regularFileContents else { throw CocoaError(.fileReadCorruptFile) }
        data = bytes
    }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

enum FarmReportPDF {
    @MainActor static func render(farmName: String, report: FarmFinancialReport) -> Data {
        let bounds = CGRect(x: 0, y: 0, width: 595, height: 842)
        let renderer = UIGraphicsPDFRenderer(bounds: bounds)
        let date = DateFormatter()
        date.dateStyle = .medium
        date.timeStyle = .none
        let period = date.string(from: report.start) + " – " + date.string(from: report.end)
        func short(_ text: String, limit: Int = 120) -> String {
            let singleLine = text.components(separatedBy: .newlines).joined(separator: " ")
            return singleLine.count > limit ? String(singleLine.prefix(limit)) + "…" : singleLine
        }
        return renderer.pdfData { context in
            var page = 0
            var y: CGFloat = 0
            func draw(_ text: String, at x: CGFloat, y: CGFloat, width: CGFloat, size: CGFloat = 11, bold: Bool = false, color: UIColor = .black, alignment: NSTextAlignment = .left, height: CGFloat = 36) {
                let paragraph = NSMutableParagraphStyle()
                paragraph.alignment = alignment
                paragraph.lineBreakMode = .byTruncatingTail
                let font = bold ? UIFont.boldSystemFont(ofSize: size) : UIFont.systemFont(ofSize: size)
                (text as NSString).draw(in: CGRect(x: x, y: y, width: width, height: height), withAttributes: [
                    .font: font, .foregroundColor: color, .paragraphStyle: paragraph
                ])
            }
            
            @MainActor
            func startPage() {
                context.beginPage()
                page += 1
                draw("PigFarm | Financial report", at: 36, y: 34, width: 523, size: 20, bold: true)
                draw(short(farmName), at: 36, y: 64, width: 523, size: 14, bold: true)
                draw(period + " · TZS", at: 36, y: 86, width: 523, color: .darkGray)
                draw("Local prototype · Page " + String(page), at: 36, y: 805, width: 523, size: 9, color: .darkGray)
                y = 120
            }
            func total(_ label: String, _ amount: Decimal, bold: Bool = false) {
                draw(label, at: 36, y: y, width: 300, bold: bold)
                draw(amount.formatted(), at: 336, y: y, width: 223, bold: bold, alignment: .right)
                y += 23
            }
            func tableHeader() {
                draw("Date / Type", at: 36, y: y, width: 130, bold: true)
                draw("Description", at: 170, y: y, width: 228, bold: true)
                draw("Amount (TZS)", at: 402, y: y, width: 157, bold: true, alignment: .right)
                y += 25
            }
            startPage()
            total("Animal sales", report.sales)
            total("Purchases", report.purchases)
            total("Other expenses", report.expenses)
            total("Total costs", report.totalCosts)
            total("Recorded balance", report.recordedBalance, bold: true)
            draw("Recorded sales minus explicitly entered costs. Not accounting profit.", at: 36, y: y + 8, width: 523, size: 10, color: .darkGray)
            y += 42
            tableHeader()
            if report.entries.isEmpty { draw("No transactions in this period.", at: 36, y: y, width: 523) }
            for entry in report.entries {
                if y + 38 > 783 { startPage(); tableHeader() }
                draw(date.string(from: entry.date), at: 36, y: y, width: 130, size: 10)
                draw(entry.kind.rawValue, at: 36, y: y + 13, width: 130, size: 10, color: .darkGray)
                draw(short(entry.description), at: 170, y: y, width: 228, height: 30)
                draw(entry.amountTZS.formatted(), at: 402, y: y, width: 157, alignment: .right)
                y += 38
            }
        }
    }
}


