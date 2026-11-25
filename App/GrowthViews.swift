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

struct AnimalProfileForm: View {
    @Environment(\.demoLanguage) private var language
    @Environment(FarmStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let pig: Pig
    @State private var breed: String
    @State private var source: String
    @State private var sireTag: String
    @State private var damTag: String
    @State private var healthNotes: String
    @State private var error: String?

    init(pig: Pig) {
        self.pig = pig
        _breed = State(initialValue: pig.breed)
        _source = State(initialValue: pig.source ?? "")
        _sireTag = State(initialValue: pig.sireTag ?? "")
        _damTag = State(initialValue: pig.damTag ?? "")
        _healthNotes = State(initialValue: pig.healthNotes ?? "")
    }

    var body: some View {
        Form {
            Section("Animal identification") {
                LabeledContent(language.text("Animal ID", "Kitambulisho cha mnyama"), value: pig.tag)
                LabeledContent(language.text("Sex", "Jinsia"), value: pig.sex.rawValue)
                LabeledContent(language.text("Birth date", "Tarehe ya kuzaliwa"), value: pig.birthDate.formatted(date: .abbreviated, time: .omitted))
                TextField(language.text("Breed", "Aina ya nguruwe"), text: $breed)
            }
            Section(language.text("Origin and family", "Asili na ukoo")) {
                TextField(language.text("Source", "Chanzo"), text: $source)
                TextField("Sire tag", text: $sireTag).textInputAutocapitalization(.characters)
                TextField("Dam tag", text: $damTag).textInputAutocapitalization(.characters)
            }
            Section(language.text("Health notes", "Maelezo ya afya")) {
                TextField("Observations", text: $healthNotes, axis: .vertical).lineLimit(3...5)
            }
            if let error { Text(error).foregroundStyle(.red) }
            Section {
                Text("Identity, birth date and sex are preserved. Use weight records or animal movement to change weight and location.")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }.scrollContentBackground(.hidden).background(Palette.background).navigationTitle(language.text("Edit animal", "Hariri mnyama")).navigationBarTitleDisplayMode(.inline).toolbar(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(language.text("Cancel", "Ghairi")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button(language.text("Save", "Hifadhi"), action: save).fontWeight(.semibold) }
            }
    }

    private func save() {
        do {
            try store.updateAnimalProfile(pig.id, update: AnimalProfileUpdate(breed: breed, source: source, sireTag: sireTag, damTag: damTag, healthNotes: healthNotes))
            dismiss()
        } catch { self.error = error.localizedDescription }
    }
}

struct WeightEntryForm: View {
    @Environment(\.demoLanguage) private var language
    @Environment(FarmStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let pig: Pig
    @State private var date = Date.now
    @State private var weight = ""
    @State private var notes = ""
    @State private var error: String?

    var body: some View {
        Form {
            Section(language.text("Animal", "Mnyama")) {
                LabeledContent(language.text("Animal ID", "Kitambulisho cha mnyama"), value: pig.tag)
                LabeledContent(language.text("Current weight", "Uzito wa sasa"), value: pig.weight.formatted() + " kg")
            }
            Section("Measurement") {
                DatePicker(language.text("Date", "Tarehe"), selection: $date, in: Calendar.current.startOfDay(for: pig.birthDate)...Date.now, displayedComponents: .date)
                TextField(language.text("Weight (kg)", "Uzito (kg)"), text: $weight).keyboardType(.decimalPad)
                TextField(language.text("Notes (optional)", "Maelezo (si lazima)"), text: $notes, axis: .vertical).lineLimit(2...5)
            }
            if let error { Text(error).foregroundStyle(.red) }
            Section {
                Text("One measurement per day. The latest dated measurement determines the displayed weight.")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }.scrollContentBackground(.hidden).background(Palette.background).navigationTitle(language.text("Record weight", "Rekodi uzito")).navigationBarTitleDisplayMode(.inline).toolbar(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(language.text("Cancel", "Ghairi")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button(language.text("Save", "Hifadhi"), action: save).fontWeight(.semibold) }
            }
    }

    private func save() {
        do {
            let value = weight.trimmingCharacters(in: .whitespacesAndNewlines)
                .replacingOccurrences(of: Locale.current.decimalSeparator ?? ".", with: ".")
            guard let kilograms = Double(value) else { throw FarmError.invalidWeight }
            try store.recordWeight(pig.id, record: WeightRecord(date: date, kilograms: kilograms, notes: notes))
            dismiss()
        } catch { self.error = error.localizedDescription }
    }
}

struct WeightHistoryView: View {
    @Environment(\.demoLanguage) private var language
    @Environment(FarmStore.self) private var store
    let pigID: UUID
    @State private var add = false

    var body: some View {
        if let pig = store.herd.pigs.first(where: { $0.id == pigID }) {
            let records = pig.weights.sorted { $0.date < $1.date }
            List {
                Section(language.text("Current weight", "Uzito wa sasa")) {
                    Text(pig.weight.formatted() + " kg").font(.largeTitle.bold())
                        .accessibilityLabel("Current weight")
                        .accessibilityValue(pig.weight.formatted() + " kilograms")
                    if let latest = records.last {
                        Text(latest.date, style: .date).font(.subheadline).foregroundStyle(.secondary)
                    } else {
                        Text("Registration weight; measurement date not recorded.")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
                if records.count >= 2 {
                    Section(language.text("Weight trend", "Mwenendo wa uzito")) {
                        Chart(records) { record in
                            LineMark(x: .value("Date", record.date), y: .value("Weight (kg)", record.kilograms))
                                .foregroundStyle(Palette.green)
                            PointMark(x: .value("Date", record.date), y: .value("Weight (kg)", record.kilograms))
                                .foregroundStyle(Palette.green)
                        }
                        .chartYAxisLabel("kg")
                        .frame(height: 200)
                        .accessibilityLabel("Weight trend. Individual values are listed below.")
                        if let first = records.first, let last = records.last {
                            LabeledContent("Recorded change (kg)", value: (last.kilograms - first.kilograms).formatted())
                        }
                    }
                }
                Section(language.text("Measurements", "Vipimo")) {
                    if records.isEmpty {
                        Text(language.text("No dated measurements yet.", "Bado hakuna vipimo vyenye tarehe.")).foregroundStyle(.secondary)
                    }
                    ForEach(Array(records.reversed())) { record in
                        VStack(alignment: .leading, spacing: 6) {
                            LabeledContent(record.date.formatted(date: .abbreviated, time: .omitted), value: record.kilograms.formatted() + " kg")
                            if let notes = record.notes { Text(notes).font(.subheadline).foregroundStyle(.secondary) }
                        }
                    }
                }
            }.scrollContentBackground(.hidden).background(Palette.background).navigationTitle(language.text("Weight history", "Historia ya uzito")).navigationBarTitleDisplayMode(.inline).toolbar(.visible, for: .navigationBar)
                .toolbar { ToolbarItem(placement: .primaryAction) { Button { add = true } label: { Label(language.text("Record weight", "Rekodi uzito"), systemImage: "plus") }.disabled(pig.status != .active) } }
                .sheet(isPresented: $add) { NavigationStack { WeightEntryForm(pig: pig) } }
        } else {
            ContentUnavailableView(language.text("Animal not found", "Mnyama hajapatikana"), systemImage: "questionmark.folder")
        }
    }
}


