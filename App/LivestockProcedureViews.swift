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

struct LivestockProceduresView: View {
    @Environment(\.demoLanguage) private var language
    @Environment(FarmStore.self) private var store
    let pigID: UUID
    @State private var entry: LivestockProcedureKind?
    private func eligible(_ pig: Pig) -> [LivestockProcedureKind] {
        LivestockProcedureKind.allCases.filter {
            ($0 != .castration || pig.sex == .male) && ($0 != .pregnancyLoss || pig.sex == .female)
        }
    }
    var body: some View {
        if let pig = store.herd.pigs.first(where: { $0.id == pigID }) {
            List {
                if pig.status == .active {
                    Section(language.text("Record activity", "Rekodi shughuli")) {
                        ForEach(eligible(pig)) { kind in
                            Button { entry = kind } label: { Label(kind.rawValue, systemImage: "plus.circle") }
                        }
                    }
                }
                Section(language.text("History", "Historia")) {
                    if pig.procedures.isEmpty { Text("No procedure or feeding records").foregroundStyle(.secondary) }
                    ForEach(pig.procedures.sorted { $0.date > $1.date }) { item in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(item.kind.rawValue).font(.headline)
                            Text(item.date, style: .date).font(.caption).foregroundStyle(.secondary)
                            Text(item.description)
                            if let kg = item.feedKg { LabeledContent("Feed (kg)", value: kg.formatted()) }
                        }.font(.subheadline).padding(.vertical, 4)
                    }
                }
                Section { Text("Historical entries only. No procedure instructions, dosage guidance or feeding recommendations.").font(.caption).foregroundStyle(.secondary) }
            }.scrollContentBackground(.hidden).background(Palette.background).navigationTitle(language.text("Livestock records", "Rekodi za mifugo")).navigationBarTitleDisplayMode(.inline).toolbar(.visible, for: .navigationBar)
                .sheet(item: $entry) { kind in NavigationStack { LivestockProcedureForm(pig: pig, kind: kind) } }
        } else { ContentUnavailableView(language.text("Animal not found", "Mnyama hajapatikana"), systemImage: "tag") }
    }
}

struct LivestockProcedureForm: View {
    @Environment(\.demoLanguage) private var language
    @Environment(FarmStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let pig: Pig
    let kind: LivestockProcedureKind
    @State private var date = Date.now
    @State private var description = ""
    @State private var feed = ""
    @State private var error: String?
    var body: some View {
        Form {
            Section(language.text("Animal", "Mnyama")) {
                LabeledContent(language.text("Animal ID", "Kitambulisho cha mnyama"), value: pig.tag)
                DatePicker("Recorded date", selection: $date, in: Calendar.current.startOfDay(for: pig.birthDate)...Date.now, displayedComponents: .date)
            }
            Section("Recorded details") {
                TextField("Description or observation", text: $description, axis: .vertical).lineLimit(3...5)
                if kind == .feeding { TextField("Recorded feed quantity (kg)", text: $feed).keyboardType(.decimalPad) }
            }
            Section { Text("Enter what has already occurred. This screen does not recommend treatments or procedures.").font(.caption).foregroundStyle(.secondary) }
            if let error { Text(error).foregroundStyle(.red) }
        }.scrollContentBackground(.hidden).background(Palette.background).navigationTitle(kind.rawValue).navigationBarTitleDisplayMode(.inline).toolbar(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(language.text("Cancel", "Ghairi")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button(language.text("Save", "Hifadhi"), action: save).fontWeight(.semibold) }
            }
    }
    private func save() {
        do {
            let text = feed.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: Locale.current.decimalSeparator ?? ".", with: ".")
            let kg = kind == .feeding ? Double(text) : nil
            try store.recordProcedure(pig.id, procedure: LivestockProcedure(kind: kind, date: date, description: description, feedKg: kg))
            dismiss()
        } catch { self.error = error.localizedDescription }
    }
}

