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

struct DispositionRow: View {
    @Environment(\.demoLanguage) private var language
    let record: AnimalDisposition
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            LabeledContent(language.text("Status", "Hali"), value: record.details.status.rawValue)
            LabeledContent(language.text("Date", "Tarehe"), value: record.date.formatted(date: .abbreviated, time: .omitted))
            switch record.details {
            case let .sale(amount, reason, details, name, phone):
                LabeledContent("Amount (TZS)", value: amount.formatted())
                LabeledContent(language.text("Reason", "Sababu"), value: reason)
                if let details { LabeledContent(language.text("Sale details", "Taarifa za mauzo"), value: details) }
                if let name { LabeledContent("Buyer name", value: name) }
                if let phone { LabeledContent("Buyer phone", value: phone) }
            case let .death(type, disease, reason):
                LabeledContent("Death type", value: type)
                if let disease { LabeledContent("Disease type", value: disease) }
                LabeledContent(language.text("Reason", "Sababu"), value: reason)
            }
        }.font(.subheadline)
    }
}

struct DispositionForm: View {
    @Environment(\.demoLanguage) private var language
    @Environment(FarmStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let pig: Pig
    let status: AnimalStatus
    @State private var date = Date.now
    @State private var amount = ""
    @State private var  reason = ""
    @State private var  details = ""
    @State private var buyerName = ""
    @State private var buyerPhone = ""
    @State private var deathType = ""
    @State private var disease = ""
    @State private var error: String?
    @State private var confirm = false
    private var isSale: Bool { status == .sold }
    var body: some View {
        Form {
            Section(language.text("Animal", "Mnyama")) {
                LabeledContent(language.text("Animal ID", "Kitambulisho cha mnyama"), value: pig.tag)
                DatePicker(language.text("Date", "Tarehe"), selection: $date, in: min(Calendar.current.startOfDay(for: pig.latestRecordDate), Date.now)...Date.now, displayedComponents: .date)
            }
            Section(isSale ? "Sale details" : "Death details") {
                if isSale {
                    TextField("Amount (whole TZS)", text: $amount).keyboardType(.numberPad)
                    TextField("Sale details (optional)", text: $details, axis: .vertical).lineLimit(2...4)
                } else {
                    TextField("Death type", text: $deathType)
                    TextField("Disease type (optional)", text: $disease)
                }
                TextField(language.text("Reason", "Sababu"), text: $reason, axis: .vertical).lineLimit(2...4)
            }
            if isSale {
                Section("Buyer (optional)") {
                    TextField("Buyer name", text: $buyerName)
                    TextField("Buyer phone", text: $buyerPhone).keyboardType(.phonePad)
                }
            }
            Section { Text("This removes the animal from active inventory and preserves its history. This demo does not support reversing the record.").font(.caption).foregroundStyle(.secondary) }
            if let error { Text(error).foregroundStyle(.red) }
        }.scrollContentBackground(.hidden).background(Palette.background).navigationTitle(isSale ? "Record sale" : "Record death").navigationBarTitleDisplayMode(.inline).toolbar(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(language.text("Cancel", "Ghairi")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button(language.text("Save", "Hifadhi")) { confirm = true } }
            }
            .confirmationDialog("Finalize animal record?", isPresented: $confirm, titleVisibility: .visible) {
                Button(isSale ? "Confirm sale" : "Confirm death", role: .destructive, action: save)
                Button(language.text("Cancel", "Ghairi"), role: .cancel) { }
            }
    }
    private func save() {
        do {
            let value: DispositionDetails
            if isSale {
                guard let amount = Int64(amount.trimmingCharacters(in: .whitespacesAndNewlines)) else { throw FarmError.invalidDisposition }
                value = .sale(amountTZS: amount, reason: reason, details: details, buyerName: buyerName, buyerPhone: buyerPhone)
            } else {
                value = .death(type: deathType, disease: disease, reason: reason)
            }
            try store.recordDisposition(pig.id, disposition: AnimalDisposition(date: date, details: value))
            dismiss()
        } catch { self.error = error.localizedDescription }
    }
}

struct FarmDispositionHistory: View {
    @Environment(FarmStore.self) private var store
    let farmID: UUID
    let status: AnimalStatus
    var body: some View {
        let animals = store.herd.records(farmID: farmID, status: status).sorted {
            ($0.disposition?.date ?? .distantPast) > ($1.disposition?.date ?? .distantPast)
        }
        List {
            if animals.isEmpty { ContentUnavailableView("No records", systemImage: "archivebox") }
            ForEach(animals) { pig in
                if let record = pig.disposition {
                    NavigationLink { PigDetail(id: pig.id) } label: {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(pig.tag).font(.headline)
                            DispositionRow(record: record)
                        }.padding(.vertical, 4)
                    }
                }
            }
        }.scrollContentBackground(.hidden).background(Palette.background).navigationTitle(status == .sold ? "Sales records" : "Death records").navigationBarTitleDisplayMode(.inline).toolbar(.visible, for: .navigationBar)
    }
}

