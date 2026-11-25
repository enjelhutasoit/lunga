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

struct ReproductionOverview: View {
    @Environment(\.demoLanguage) private var language
    @Environment(FarmStore.self) private var store
    private var females: [Pig] { store.herd.records().filter { $0.sex == .female } }
    var body: some View {
        List {
            if females.isEmpty {
                ContentUnavailableView("No female animals", systemImage: "tag", description: Text("Register a female animal to record reproduction."))
            }
            ForEach(females) { pig in
                NavigationLink { ReproductionHistory(pigID: pig.id) } label: {
                    LabeledContent {
                        Text(pig.reproduction.count.formatted() + " records").foregroundStyle(.secondary)
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(pig.tag).font(.headline)
                            Text(pig.breed).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }.scrollContentBackground(.hidden).background(Palette.background).navigationTitle(language.text("Reproduction", "Uzazi")).navigationBarTitleDisplayMode(.inline).toolbar(.visible, for: .navigationBar)
    }
}

struct ReproductionHistory: View {
    @Environment(\.demoLanguage) private var language
    @Environment(FarmStore.self) private var store
    let pigID: UUID
    @State private var entry: ReproductionKind?
    @State private var filter: ReproductionKind?
    var body: some View {
        if let pig = store.herd.pigs.first(where: { $0.id == pigID && $0.sex == .female }) {
            List {
                Section(language.text("Record activity", "Rekodi shughuli")) {
                    ForEach(ReproductionKind.allCases) { kind in
                        Button { entry = kind } label: { Label(kind.rawValue, systemImage: "plus.circle") }.disabled(pig.status != .active)
                    }
                }
                Section(language.text("History", "Historia")) {
                    Picker(language.text("Type", "Aina"), selection: $filter) {
                        Text(language.text("All", "Zote")).tag(nil as ReproductionKind?)
                        ForEach(ReproductionKind.allCases) { kind in Text(kind.rawValue).tag(Optional(kind)) }
                    }
                    let records = pig.reproduction.filter { filter == nil || $0.details.kind == filter }.sorted {
                        if $0.date != $1.date { return $0.date > $1.date }
                        return $0.id.uuidString < $1.id.uuidString
                    }
                    if records.isEmpty { Text(language.text("No matching records", "Hakuna rekodi zinazolingana")).foregroundStyle(.secondary) }
                    ForEach(records) { record in ReproductionRow(record: record) }
                }
                Section { Text("Records are observations and historical entries, not reproductive predictions or treatment recommendations.").font(.caption).foregroundStyle(.secondary) }
            }.scrollContentBackground(.hidden).background(Palette.background).navigationTitle(pig.tag + " · Reproduction").navigationBarTitleDisplayMode(.inline).toolbar(.visible, for: .navigationBar)
                .sheet(item: $entry) { kind in NavigationStack { ReproductionForm(pig: pig, kind: kind) } }
        } else {
            ContentUnavailableView("Animal unavailable", systemImage: "questionmark.folder")
        }
    }
}

struct ReproductionRow: View {
    @Environment(\.demoLanguage) private var language
    let record: ReproductionRecord
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(record.details.kind.rawValue).font(.headline)
            Text(record.date, style: .date).font(.caption).foregroundStyle(.secondary)
            switch record.details {
            case let .heatDetection(onHeat):
                LabeledContent("On heat", value: onHeat ? "Yes" : "No")
            case let .pregnancyCheck(pregnant):
                LabeledContent("Pregnant (reported)", value: pregnant ? "Yes" : "No")
            case let .insemination(type, boarID, source, phone):
                LabeledContent("Insemination type", value: type)
                if let boarID { LabeledContent("Boar ID", value: boarID) }
                if let source { LabeledContent(language.text("Source", "Chanzo"), value: source) }
                if let phone { LabeledContent("Source phone", value: phone) }
            case let .farrowing(alive, dead, mummified, weight):
                LabeledContent("Alive", value: alive.formatted())
                LabeledContent("Dead", value: dead.formatted())
                LabeledContent("Mummified", value: mummified.formatted())
                if let weight { LabeledContent("Average weight (kg)", value: weight.formatted()) }
            case let .weaning(piglets, breed, crossBreed):
                LabeledContent("Piglets", value: piglets.formatted())
                LabeledContent("Breed type", value: breed)
                if let crossBreed { LabeledContent("Cross breed", value: crossBreed) }
            }
        }.font(.subheadline).padding(.vertical, 6)
    }
}

struct ReproductionForm: View {
    @Environment(\.demoLanguage) private var language
    @Environment(FarmStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let pig: Pig
    let kind: ReproductionKind
    @State private var date = Date.now
    @State private var observation: Bool?
    @State private var type = ""
    @State private var boarID = ""
    @State private var source = ""
    @State private var sourcePhone = ""
    @State private var alive = ""
    @State private var dead = "0"
    @State private var mummified = "0"
    @State private var weight = ""
    @State private var piglets = ""
    @State private var breed = ""
    @State private var crossBreed = ""
    @State private var error: String?
    var body: some View {
        Form {
            Section(language.text("Animal", "Mnyama")) {
                LabeledContent(language.text("Animal ID", "Kitambulisho cha mnyama"), value: pig.tag)
                if kind == .heatDetection || kind == .insemination {
                    LabeledContent("Animal age", value: age)
                }
                DatePicker(kind == .weaning ? "Start date" : "Date", selection: $date, in: Calendar.current.startOfDay(for: pig.birthDate)...Date.now, displayedComponents: .date)
            }
            Section(kind.rawValue) {
                switch kind {
                case .heatDetection, .pregnancyCheck:
                    Picker(kind == .heatDetection ? "On heat" : "Pregnant", selection: $observation) {
                        Text("Select").tag(nil as Bool?)
                        Text("Yes").tag(Optional(true))
                        Text("No").tag(Optional(false))
                    }
                case .insemination:
                    TextField("Insemination type", text: $type)
                    TextField("Boar ID (optional)", text: $boarID).textInputAutocapitalization(.characters)
                    TextField("Source (optional)", text: $source)
                    TextField("Source phone (optional)", text: $sourcePhone).keyboardType(.phonePad)
                case .farrowing:
                    TextField("Alive piglets", text: $alive).keyboardType(.numberPad)
                    TextField("Dead piglets", text: $dead).keyboardType(.numberPad)
                    TextField("Mummified piglets", text: $mummified).keyboardType(.numberPad)
                    TextField("Average piglet weight (kg, optional)", text: $weight).keyboardType(.decimalPad)
                case .weaning:
                    TextField("Number of piglets", text: $piglets).keyboardType(.numberPad)
                    TextField("Breed type", text: $breed)
                    TextField("Cross breed (optional)", text: $crossBreed)
                }
            }
            if let error { Text(error).foregroundStyle(.red) }
        }.scrollContentBackground(.hidden).background(Palette.background).navigationTitle(kind.rawValue).navigationBarTitleDisplayMode(.inline).toolbar(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(language.text("Cancel", "Ghairi")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button(language.text("Save", "Hifadhi"), action: save).fontWeight(.semibold) }
            }
    }
    private var age: String {
        let formatter = DateComponentsFormatter()
        formatter.allowedUnits = [.year, .month, .day]
        formatter.unitsStyle = .abbreviated
        formatter.maximumUnitCount = 2
        return formatter.string(from: pig.birthDate, to: max(pig.birthDate, date)) ?? "—"
    }
    private func count(_ value: String) throws -> Int {
        guard let number = Int(value.trimmingCharacters(in: .whitespacesAndNewlines)) else { throw FarmError.invalidLitter }
        return number
    }
    private func details() throws -> ReproductionDetails {
        switch kind {
        case .heatDetection:
            guard let observation else { throw FarmError.invalidReproduction }
            return .heatDetection(onHeat: observation)
        case .pregnancyCheck:
            guard let observation else { throw FarmError.invalidReproduction }
            return .pregnancyCheck(pregnant: observation)
        case .insemination:
            return .insemination(type: type, boarID: boarID, source: source, sourcePhone: sourcePhone)
        case .farrowing:
            let text = weight.trimmingCharacters(in: .whitespacesAndNewlines)
            let value = Double(text.replacingOccurrences(of: Locale.current.decimalSeparator ?? ".", with: "."))
            if !text.isEmpty && value == nil { throw FarmError.invalidLitter }
            return .farrowing(alive: try count(alive), dead: try count(dead), mummified: try count(mummified), averageWeightKg: value)
        case .weaning:
            return .weaning(piglets: try count(piglets), breed: breed, crossBreed: crossBreed)
        }
    }
    private func save() {
        do {
            try store.recordReproduction(pig.id, ReproductionRecord(date: date, details: try details()))
            dismiss()
        } catch { self.error = error.localizedDescription }
    }
}

