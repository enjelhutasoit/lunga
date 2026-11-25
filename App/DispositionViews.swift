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
    let record: AnimalDisposition
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            LabeledContent("Status", value: record.details.status.rawValue)
            LabeledContent("Date", value: record.date.formatted(date: .abbreviated, time: .omitted))
            switch record.details {
            case let .sale(amount, reason, details, name, phone):
                LabeledContent("Amount (TZS)", value: amount.formatted())
                LabeledContent("Reason", value: reason)
                if let details { LabeledContent("Sale details", value: details) }
                if let name { LabeledContent("Buyer name", value: name) }
                if let phone { LabeledContent("Buyer phone", value: phone) }
            case let .death(type, disease, reason):
                LabeledContent("Death type", value: type)
                if let disease { LabeledContent("Disease type", value: disease) }
                LabeledContent("Reason", value: reason)
            }
        }.font(.subheadline)
    }
}

struct DispositionForm: View {
    @Environment(FarmStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let pig: Pig
    let status: AnimalStatus
    @State private var date = Date.now
    @State private var amount = "", reason = "", details = "", buyerName = "", buyerPhone = ""
    @State private var deathType = "", disease = ""
    @State private var error: String?
    @State private var confirm = false
    private var isSale: Bool { status == .sold }
    var body: some View {
        Form {
            Section("Animal") {
                LabeledContent("Animal ID", value: pig.tag)
                DatePicker("Date", selection: $date, in: min(Calendar.current.startOfDay(for: pig.latestRecordDate), Date.now)...Date.now, displayedComponents: .date)
            }
            Section(isSale ? "Sale details" : "Death details") {
                if isSale {
                    TextField("Amount (whole TZS)", text: $amount).keyboardType(.numberPad)
                    TextField("Sale details (optional)", text: $details, axis: .vertical).lineLimit(2...4)
                } else {
                    TextField("Death type", text: $deathType)
                    TextField("Disease type (optional)", text: $disease)
                }
                TextField("Reason", text: $reason, axis: .vertical).lineLimit(2...4)
            }
            if isSale {
                Section("Buyer (optional)") {
                    TextField("Buyer name", text: $buyerName)
                    TextField("Buyer phone", text: $buyerPhone).keyboardType(.phonePad)
                }
            }
            Section { Text("This removes the animal from active inventory and preserves its history. This demo does not support reversing the record.").font(.caption).foregroundStyle(.secondary) }
            if let error { Text(error).foregroundStyle(.red) }
        }.navigationTitle(isSale ? "Record sale" : "Record death").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save") { confirm = true } }
            }
            .confirmationDialog("Finalize animal record?", isPresented: $confirm, titleVisibility: .visible) {
                Button(isSale ? "Confirm sale" : "Confirm death", role: .destructive, action: save)
                Button("Cancel", role: .cancel) { }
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
        }.navigationTitle(status == .sold ? "Sales records" : "Death records")
    }
}

