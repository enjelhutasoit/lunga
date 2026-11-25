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

struct VaccinationForm: View {
    @Environment(\.demoLanguage) private var language
    @Environment(FarmStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let pig: Pig
    @State private var name = ""
    @State private var notes = ""
    @State private var quantity = ""
    @State private var withdrawal = ""
    @State private var reason = ""
    @State private var vetName = ""
    @State private var vetPhone = ""
    @State private var cost = ""
    @State private var date = Date.now
    @State private var hasExpiry = false
    @State private var expiry = Date.now
    @State private var error: String?
    var body: some View {
        Form {
            Section(language.text("Animal", "Mnyama")) { LabeledContent(language.text("Animal ID", "Kitambulisho cha mnyama"), value: pig.tag) }
            Section("Vaccination details") {
                TextField("Vaccine type", text: $name)
                DatePicker("Date administered", selection: $date, in: Calendar.current.startOfDay(for: pig.birthDate)...Date.now, displayedComponents: .date)
                Toggle("Record drug expiry date", isOn: $hasExpiry)
                if hasExpiry { DatePicker("Drug expiry date", selection: $expiry, displayedComponents: .date) }
                TextField("Drug quantity (ml)", text: $quantity).keyboardType(.decimalPad)
                TextField("Withdrawal time (days)", text: $withdrawal).keyboardType(.numberPad)
                TextField(language.text("Reason", "Sababu"), text: $reason, axis: .vertical).lineLimit(2...4)
            }
            Section("Veterinarian (optional)") {
                TextField("Vet name", text: $vetName)
                TextField("Vet phone number", text: $vetPhone).keyboardType(.phonePad)
                TextField("Vet cost (TZS)", text: $cost).keyboardType(.decimalPad)
            }
            Section("Notes") { TextField(language.text("Notes (optional)", "Maelezo (si lazima)"), text: $notes, axis: .vertical).lineLimit(3...5) }
            if let error { Section { Text(error).foregroundStyle(.red) } }
            Section { Text("Record supplied values only. This demo does not recommend doses or calculate safe withdrawal periods.").font(.caption).foregroundStyle(.secondary) }
        }.navigationTitle(language.text("Record vaccination", "Rekodi chanjo")).navigationBarTitleDisplayMode(.inline).toolbar(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(language.text("Cancel", "Ghairi")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button(language.text("Save", "Hifadhi"), action: save).fontWeight(.semibold) }
            }
    }
    private func decimal(_ text: String, error: FarmError) throws -> Double? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let separator = Locale.current.decimalSeparator ?? "."
        guard let value = Double(trimmed.replacingOccurrences(of: separator, with: ".")), value.isFinite else { throw error }
        return value
    }
    private func save() {
        do {
            let daysText = withdrawal.trimmingCharacters(in: .whitespacesAndNewlines)
            let days = Int(daysText)
            if !daysText.isEmpty && days == nil { throw FarmError.invalidWithdrawal }
            let record = Vaccination(name: name, date: date, notes: notes,
                expiryDate: hasExpiry ? expiry : nil,
                quantityML: try decimal(quantity, error: .invalidQuantity),
                withdrawalDays: days, reason: reason, vetName: vetName, vetPhone: vetPhone,
                costTZS: try decimal(cost, error: .invalidCost))
            try store.vaccinate(pig.id, record)
            dismiss()
        } catch { self.error = error.localizedDescription }
    }
}
struct VaccinationRow: View {
    @Environment(\.demoLanguage) private var language
    let record: Vaccination
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Vaccine type").foregroundStyle(.secondary)
                        Text(record.name).fontWeight(.semibold)
                    }
                    Spacer(minLength: 16)
                    VStack(alignment: .trailing, spacing: 8) {
                        Text("Administered on").foregroundStyle(.secondary)
                        Text(record.date.formatted(date: .abbreviated, time: .omitted)).fontWeight(.semibold)
                    }
                }
                VStack(alignment: .leading, spacing: 8) {
                    LabeledContent("Vaccine type", value: record.name)
                    LabeledContent("Administered on", value: record.date.formatted(date: .abbreviated, time: .omitted))
                }
            }
            if let expiry = record.expiryDate { LabeledContent("Drug expiry date", value: expiry.formatted(date: .abbreviated, time: .omitted)) }
            if let quantity = record.quantityML { LabeledContent("Drug quantity (ml)", value: quantity.formatted()) }
            if let days = record.withdrawalDays { LabeledContent("Withdrawal time (days)", value: days.formatted()) }
            if let reason = record.reason { LabeledContent(language.text("Reason", "Sababu"), value: reason) }
            if let vet = record.vetName { LabeledContent("Vet name", value: vet) }
            if let phone = record.vetPhone { LabeledContent("Vet phone number", value: phone) }
            if let cost = record.costTZS { LabeledContent("Vet cost (TZS)", value: cost.formatted()) }
            if !record.notes.isEmpty { Text(record.notes).font(.caption).foregroundStyle(.secondary) }
        }.font(.subheadline).padding(.vertical, 6)
    }
}
struct MedicationForm: View {
    @Environment(\.demoLanguage) private var language
    @Environment(FarmStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let pig: Pig
    @State private var drug = ""
    @State private var disease = ""
    @State private var duration = ""
    @State private var quantity = ""
    @State private var withdrawal = ""
    @State private var vetName = ""
    @State private var vetPhone = ""
    @State private var date = Date.now
    @State private var hasExpiry = false
    @State private var expiry = Date.now
    @State private var error: String?
    var body: some View {
        Form {
            Section(language.text("Animal", "Mnyama")) { LabeledContent(language.text("Animal ID", "Kitambulisho cha mnyama"), value: pig.tag) }
            Section("Medication details") {
                TextField("Drug used", text: $drug)
                TextField("Disease type", text: $disease)
                DatePicker("Date of diagnosis", selection: $date, in: Calendar.current.startOfDay(for: pig.birthDate)...Date.now, displayedComponents: .date)
                TextField("Drug duration (days)", text: $duration).keyboardType(.numberPad)
                Toggle("Record drug expiry date", isOn: $hasExpiry)
                if hasExpiry { DatePicker("Drug expiry date", selection: $expiry, displayedComponents: .date) }
                TextField("Drug quantity (ml)", text: $quantity).keyboardType(.decimalPad)
                TextField("Withdrawal time (days)", text: $withdrawal).keyboardType(.numberPad)
            }
            Section("Veterinarian (optional)") {
                TextField("Vet name", text: $vetName)
                TextField("Vet phone number", text: $vetPhone).keyboardType(.phonePad)
            }
            if let error { Section { Text(error).foregroundStyle(.red) } }
            Section { Text("Record supplied values only. This demo does not recommend treatment or determine safe withdrawal periods.").font(.caption).foregroundStyle(.secondary) }
        }.navigationTitle(language.text("Record medication", "Rekodi dawa")).navigationBarTitleDisplayMode(.inline).toolbar(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(language.text("Cancel", "Ghairi")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button(language.text("Save", "Hifadhi"), action: save).fontWeight(.semibold) }
            }
    }
    private func wholeNumber(_ text: String, error: FarmError) throws -> Int? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        guard let number = Int(trimmed) else { throw error }
        return number
    }
    private func volume() throws -> Double? {
        let trimmed = quantity.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let separator = Locale.current.decimalSeparator ?? "."
        guard let number = Double(trimmed.replacingOccurrences(of: separator, with: ".")), number.isFinite else { throw FarmError.invalidQuantity }
        return number
    }
    private func save() {
        do {
            let record = Medication(drug: drug, disease: disease, date: date,
                durationDays: try wholeNumber(duration, error: .invalidDuration),
                expiryDate: hasExpiry ? expiry : nil, quantityML: try volume(),
                withdrawalDays: try wholeNumber(withdrawal, error: .invalidWithdrawal),
                vetName: vetName, vetPhone: vetPhone)
            try store.medicate(pig.id, record)
            dismiss()
        } catch { self.error = error.localizedDescription }
    }
}
struct MedicationRow: View {
    let record: Medication
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(record.drug).font(.headline)
            LabeledContent("Disease type", value: record.disease)
            LabeledContent("Date of diagnosis", value: record.date.formatted(date: .abbreviated, time: .omitted))
            if let duration = record.durationDays { LabeledContent("Drug duration (days)", value: duration.formatted()) }
            if let expiry = record.expiryDate { LabeledContent("Drug expiry date", value: expiry.formatted(date: .abbreviated, time: .omitted)) }
            if let quantity = record.quantityML { LabeledContent("Drug quantity (ml)", value: quantity.formatted()) }
            if let days = record.withdrawalDays { LabeledContent("Withdrawal time (days)", value: days.formatted()) }
            if let vet = record.vetName { LabeledContent("Vet name", value: vet) }
            if let phone = record.vetPhone { LabeledContent("Vet phone number", value: phone) }
        }.font(.subheadline).padding(.vertical, 6)
    }
}
struct DewormingForm: View {
    @Environment(\.demoLanguage) private var language
    @Environment(FarmStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let pig: Pig
    @State private var date = Date.now
    @State private var drug = ""
    @State private var error: String?
    var body: some View {
        Form {
            Section(language.text("Animal", "Mnyama")) {
                LabeledContent(language.text("Animal ID", "Kitambulisho cha mnyama"), value: pig.tag)
                if let last = pig.dewormings.map(\.date).max() {
                    LabeledContent("Last deworming", value: last.formatted(date: .abbreviated, time: .omitted))
                } else { LabeledContent("Last deworming", value: "Not recorded") }
            }
            Section("Deworming details") {
                DatePicker(language.text("Date", "Tarehe"), selection: $date, in: Calendar.current.startOfDay(for: pig.birthDate)...Date.now, displayedComponents: .date)
                TextField("Drug used", text: $drug)
            }
            if let error { Text(error).foregroundStyle(.red) }
            Section { Text("Record supplied values only. Next deworming dates are not calculated by this demo.").font(.caption).foregroundStyle(.secondary) }
        }.navigationTitle(language.text("Record deworming", "Rekodi dawa ya minyoo")).navigationBarTitleDisplayMode(.inline).toolbar(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(language.text("Cancel", "Ghairi")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button(language.text("Save", "Hifadhi"), action: save).fontWeight(.semibold) }
            }
    }
    private func save() {
        do { try store.deworm(pig.id, Deworming(date: date, drug: drug)); dismiss() }
        catch { self.error = error.localizedDescription }
    }
}
struct HealthCheckForm: View {
    @Environment(\.demoLanguage) private var language
    @Environment(FarmStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let pig: Pig
    @State private var date = Date.now
    @State private var symptoms = ""
    @State private var temperature = ""
    @State private var comment = ""
    @State private var error: String?
    var body: some View {
        Form {
            Section(language.text("Animal", "Mnyama")) { LabeledContent(language.text("Animal ID", "Kitambulisho cha mnyama"), value: pig.tag) }
            Section("Health observations") {
                DatePicker(language.text("Date", "Tarehe"), selection: $date, in: Calendar.current.startOfDay(for: pig.birthDate)...Date.now, displayedComponents: .date)
                TextField("Symptoms", text: $symptoms, axis: .vertical).lineLimit(2...5)
                TextField("Animal temperature (°C)", text: $temperature).keyboardType(.decimalPad)
                TextField("Comment (optional)", text: $comment, axis: .vertical).lineLimit(2...5)
            }
            if let error { Text(error).foregroundStyle(.red) }
            Section { Text("Observations are not a diagnosis. Consult a qualified veterinarian for assessment.").font(.caption).foregroundStyle(.secondary) }
        }.navigationTitle(language.text("Record health check", "Rekodi uchunguzi wa afya")).navigationBarTitleDisplayMode(.inline).toolbar(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(language.text("Cancel", "Ghairi")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button(language.text("Save", "Hifadhi"), action: save).fontWeight(.semibold) }
            }
    }
    private func save() {
        do {
            let text = temperature.trimmingCharacters(in: .whitespacesAndNewlines)
            let separator = Locale.current.decimalSeparator ?? "."
            let value = Double(text.replacingOccurrences(of: separator, with: "."))
            if !text.isEmpty && value == nil { throw FarmError.invalidTemperature }
            try store.recordHealthCheck(pig.id, HealthCheck(date: date, symptoms: symptoms, temperatureC: value, comment: comment))
            dismiss()
        } catch { self.error = error.localizedDescription }
    }
}
struct HealthActivityRow: View {
    let item: HealthActivity
    private var icon: String {
        switch item.kind {
        case .vaccination: "syringe"
        case .medication: "cross.case"
        case .deworming: "calendar.badge.plus"
        case .check: "stethoscope"
        }
    }
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon).foregroundStyle(Palette.green).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 5) {
                Text(item.tag).font(.headline)
                Text(item.kind.rawValue + " · " + item.summary).font(.subheadline).foregroundStyle(.secondary)
                Text(item.date, style: .date).font(.caption).foregroundStyle(.secondary)
            }
        }
    }
}
struct HealthView: View {
    @Environment(\.demoLanguage) private var language
    @Environment(FarmStore.self) private var store
    var body: some View {
        List {
            Section("Recent health activity") {
                if store.herd.healthActivity.isEmpty { Text("No health activity recorded").foregroundStyle(.secondary) }
                ForEach(store.herd.healthActivity) { item in
                    NavigationLink { PigDetail(id: item.pigID) } label: { HealthActivityRow(item: item) }
                }
            }
            Section("Animal health records") {
                ForEach(store.herd.pigs) { pig in
                    NavigationLink { PigDetail(id: pig.id) } label: {
                        VStack(alignment: .leading, spacing: 5) {
                            Text(pig.tag).font(.headline)
                            Text(pig.breed).font(.caption).foregroundStyle(.secondary)
                            Text("\(pig.vaccinations.count) vaccinations · \(pig.medications.count) medications")
                            Text("\(pig.dewormings.count) dewormings · \(pig.healthChecks.count) checks")
                        }.font(.subheadline)
                    }
                }
            }
            Section { Text("Recorded observations do not establish an animal's health or treatment status.").font(.caption).foregroundStyle(.secondary) }
        }.navigationTitle(language.text("Animal health", "Afya ya wanyama")).navigationBarTitleDisplayMode(.inline).toolbar(.visible, for: .navigationBar)
    }
}



private enum ActivityDateFilter: String, CaseIterable, Hashable {
    case all = "All", today = "Today", week = "This week", month = "This month"

    func includes(_ date: Date, now: Date = .now, calendar: Calendar = .current) -> Bool {
        switch self {
        case .all: return true
        case .today: return calendar.isDate(date, inSameDayAs: now)
        case .week:
            guard let period = calendar.dateInterval(of: .weekOfYear, for: now) else { return false }
            return date >= period.start && date < period.end
        case .month:
            guard let period = calendar.dateInterval(of: .month, for: now) else { return false }
            return date >= period.start && date < period.end
        }
    }
}

private struct FarmActivityEntry: Identifiable {
    let id: String
    let pigID: UUID
    let tag: String
    let date: Date
    let operation: String
    let summary: String
}

struct FarmActivityTimelineView: View {
    @Environment(FarmStore.self) private var store
    @Environment(\.demoLanguage) private var language
    @State private var filter: ActivityDateFilter = .all

    private var entries: [FarmActivityEntry] {
        var result: [FarmActivityEntry] = store.herd.healthActivity.map {
            FarmActivityEntry(id: "health-\($0.pigID)-\($0.id)-\($0.kind.rawValue)", pigID: $0.pigID, tag: $0.tag, date: $0.date, operation: $0.kind.rawValue, summary: $0.summary)
        }
        for pig in store.herd.pigs {
            func add(_ id: UUID, _ date: Date, _ operation: String, _ summary: String) {
                result.append(FarmActivityEntry(id: "\(pig.id)-\(operation)-\(id)", pigID: pig.id, tag: pig.tag, date: date, operation: operation, summary: summary))
            }
            for item in pig.reproduction { add(item.id, item.date, item.details.kind.rawValue, "Reproduction record added") }
            for item in pig.movements { add(item.id, item.date, "Animal movement", "Movement recorded") }
            for item in pig.weights { add(item.id, item.date, "Weight", item.kilograms.formatted() + " kg") }
            for item in pig.procedures { add(item.id, item.date, item.kind.rawValue, item.description) }
            if let item = pig.disposition { add(pig.id, item.date, item.details.status.rawValue, "Disposition recorded") }
        }
        return result.filter { filter.includes($0.date) }.sorted {
            $0.date == $1.date ? $0.id < $1.id : $0.date > $1.date
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Menu {
                        ForEach(ActivityDateFilter.allCases, id: \.self) { item in
                            Button { filter = item } label: {
                                if item == filter { Label(item.rawValue, systemImage: "checkmark") }
                                else { Text(item.rawValue) }
                            }
                        }
                    } label: {
                        Label { Text(language.text("Filter by date", "Chuja kwa tarehe") + " · " + filter.rawValue) } icon: { ReferenceIcons.image("ReferenceFilterIcon", fallback: "line.3.horizontal.decrease") }
                            .font(.subheadline).padding(.horizontal, 16).padding(.vertical, 10)
                            .background(Palette.card, in: Capsule())
                    }.buttonStyle(.plain)
                    Spacer(minLength: 0)
                }
                NavigationLink { RecordsView() } label: {
                    ActionRow(title: language.text("Animal records", "Rekodi za wanyama"), subtitle: language.text("Browse and register animals", "Vinjari na sajili wanyama"), icon: "tag")
                }.buttonStyle(.plain)
                if entries.isEmpty {
                    ContentUnavailableView("No matching activities", systemImage: "calendar")
                } else {
                    VStack(spacing: 0) {
                        ForEach(entries) { item in
                            NavigationLink { PigDetail(id: item.pigID) } label: {
                                HStack(alignment: .center, spacing: 12) {
                                    VStack(alignment: .leading, spacing: 8) {
                                        LabeledContent("Recording Date", value: item.date.formatted(date: .abbreviated, time: .omitted))
                                        LabeledContent("Farm Operation", value: item.operation)
                                        LabeledContent("Tag ID", value: item.tag)
                                        LabeledContent("Status", value: item.summary)
                                    }.font(.subheadline)
                                    Image(systemName: "chevron.right").foregroundStyle(Palette.green).accessibilityHidden(true)
                                }.padding(14)
                            }.buttonStyle(.plain)
                            Divider()
                        }
                    }.background(Palette.card, in: RoundedRectangle(cornerRadius: 16)).clipShape(RoundedRectangle(cornerRadius: 16))
                }
                Text("Only dated local records are shown. Registration timestamps are not available.").font(.caption).foregroundStyle(.secondary)
            }.padding(14)
        }.background(Palette.background)
            .navigationTitle(language.text("Recent Farm Activities", "Shughuli za hivi karibuni")).navigationBarTitleDisplayMode(.inline).toolbar(.visible, for: .navigationBar)
            .navigationBarTitleDisplayMode(.inline)
    }
}
