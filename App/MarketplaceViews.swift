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

struct MarketplaceView: View {
    @Environment(\.demoLanguage) private var language
    @Environment(FarmStore.self) private var store
    @State private var query = ""
    @State private var quantities: [String: Int] = [:]
    @State private var checkout = false
    @State private var addListing = false
    @State private var showOrders = false
    private var products: [MarketProduct] {
        let term = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return MarketProduct.catalog.filter { term.isEmpty || $0.name.localizedCaseInsensitiveContains(term) || $0.category.localizedCaseInsensitiveContains(term) }
    }
    var body: some View {
        List {
            Section {
                Label("Simulation only — no real marketplace or payments", systemImage: "info.circle")
                    .font(.subheadline).foregroundStyle(.secondary)
                NavigationLink { MyAnimalListingsView() } label: {
                    LabeledContent(language.text("My listings", "Matangazo yangu"), value: store.herd.availableListings.count.formatted())
                }
                Button { addListing = true } label: { Label("List an animal", systemImage: "plus.circle") }
                Button { showOrders = true } label: { Label("Demo order history", systemImage: "clock") }
            }
            Section(language.text("Sample product catalog", "Orodha ya bidhaa za mfano")) {
                if products.isEmpty { Text("No matching products").foregroundStyle(.secondary) }
                ForEach(products) { product in
                    VStack(alignment: .leading, spacing: 9) {
                        HStack(alignment: .top, spacing: 12) {
                            Image(systemName: product.symbol).font(.title2).foregroundStyle(Palette.ink)
                                .frame(width: 48, height: 48)
                                .background(Palette.lime, in: RoundedRectangle(cornerRadius: 12))
                                .accessibilityHidden(true)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(product.name).font(.headline)
                                Text(product.category).font(.caption).foregroundStyle(.secondary)
                                Text(product.priceTZS.formatted() + " TZS").font(.subheadline.bold())
                                Text("\(store.herd.availableStock(for: product)) demo units available").font(.caption).foregroundStyle(.secondary)
                            }
                        }
                        let count = quantities[product.id, default: 0]
                        let available = store.herd.availableStock(for: product)
                        HStack {
                            Button { setQuantity(max(0, count - 1), for: product.id) } label: { Image(systemName: "minus.circle") }
                                .accessibilityLabel("Remove one " + product.name).disabled(count == 0)
                            Text("In cart: \(count)").font(.subheadline.monospacedDigit())
                            Button { setQuantity(count + 1, for: product.id) } label: { Image(systemName: "plus.circle.fill") }
                                .accessibilityLabel("Add one " + product.name).disabled(count >= available)
                        }.buttonStyle(.borderless)
                    }.padding(.vertical, 5)
                }
            }
        }.navigationTitle(language.text("Marketplace", "Soko"))
            .searchable(text: $query, prompt: "Search sample products")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button { checkout = true } label: { Label("Cart (\(quantities.values.reduce(0, +)))", systemImage: "cart") }
                        .disabled(quantities.isEmpty)
                }
            }
            .sheet(isPresented: $checkout) { NavigationStack { DemoCheckoutView(quantities: $quantities) } }
            .sheet(isPresented: $addListing) { NavigationStack { AnimalListingForm() } }
            .sheet(isPresented: $showOrders) { NavigationStack { DemoOrderHistoryView() } }
    }
    private func setQuantity(_ quantity: Int, for id: String) {
        if quantity > 0 { quantities[id] = quantity } else { quantities.removeValue(forKey: id) }
    }
}

struct MyAnimalListingsView: View {
    @Environment(\.demoLanguage) private var language
    @Environment(FarmStore.self) private var store
    @State private var add = false
    @State private var removing: UUID?
    @State private var error: String?
    var body: some View {
        List {
            Section { Text("Listings stay on this device. They are not published and do not sell animals. Record an actual sale separately in the animal profile.").font(.caption).foregroundStyle(.secondary) }
            Section("Available listings") {
                if store.herd.availableListings.isEmpty { Text("No available listings").foregroundStyle(.secondary) }
                ForEach(store.herd.availableListings) { listing in
                    if let pig = store.herd.pigs.first(where: { $0.id == listing.pigID }) {
                        VStack(alignment: .leading, spacing: 8) {
                            NavigationLink { PigDetail(id: pig.id) } label: {
                                VStack(alignment: .leading, spacing: 5) {
                                    Text(pig.tag + " · " + pig.breed).font(.headline)
                                    Text(listing.priceTZS.formatted() + " TZS").font(.subheadline.bold())
                                    Text(listing.description).font(.subheadline)
                                    Text(listing.date, style: .date).font(.caption).foregroundStyle(.secondary)
                                }
                            }
                            Button("Remove listing", role: .destructive) { removing = listing.id }.buttonStyle(.borderless)
                        }.padding(.vertical, 4)
                    }
                }
            }
            let archived = store.herd.listings.filter { item in !store.herd.availableListings.contains(where: { $0.id == item.id }) }
            if !archived.isEmpty {
                Section("Unavailable listings") {
                    ForEach(archived) { listing in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(store.herd.pigs.first(where: { $0.id == listing.pigID })?.tag ?? "Unavailable animal").font(.headline)
                            Text("Animal no longer active").font(.caption).foregroundStyle(.secondary)
                            Text(listing.priceTZS.formatted() + " TZS")
                            Button("Remove listing", role: .destructive) { removing = listing.id }.buttonStyle(.borderless)
                        }
                    }
                }
            }
            if let error { Text(error).foregroundStyle(.red) }
        }.navigationTitle(language.text("My listings", "Matangazo yangu"))
            .toolbar { ToolbarItem(placement: .primaryAction) { Button { add = true } label: { Label("Add listing", systemImage: "plus") } } }
            .sheet(isPresented: $add) { NavigationStack { AnimalListingForm() } }
            .confirmationDialog("Remove this local listing?", isPresented: Binding(get: { removing != nil }, set: { if !$0 { removing = nil } }), titleVisibility: .visible, presenting: removing) { id in
                Button(language.text("Remove", "Ondoa"), role: .destructive) {
                    do { try store.removeListing(id: id) } catch { self.error = error.localizedDescription }
                    removing = nil
                }
                Button(language.text("Cancel", "Ghairi"), role: .cancel) { removing = nil }
            }
    }
}

struct AnimalListingForm: View {
    @Environment(\.demoLanguage) private var language
    @Environment(FarmStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var pigID: UUID?
    @State private var amount = ""
    @State private var description = ""
    @State private var error: String?
    private var eligible: [Pig] {
        store.herd.records(status: .active).filter { pig in !store.herd.listings.contains(where: { $0.pigID == pig.id }) }
    }
    var body: some View {
        Form {
            Section("Animal listing") {
                Picker(language.text("Animal", "Mnyama"), selection: $pigID) {
                    Text("Select an animal").tag(nil as UUID?)
                    ForEach(eligible) { pig in Text(pig.tag + " · " + pig.breed).tag(Optional(pig.id)) }
                }
                if eligible.isEmpty { Text("No unlisted active animals").foregroundStyle(.secondary) }
                TextField("Price (whole TZS)", text: $amount).keyboardType(.numberPad)
                TextField(language.text("Description", "Maelezo"), text: $description, axis: .vertical).lineLimit(3...6)
            }
            Section { Text("This is a local draft listing. Nothing is sent to a server or shared with other users.").font(.caption).foregroundStyle(.secondary) }
            if let error { Text(error).foregroundStyle(.red) }
        }.navigationTitle(language.text("List animal", "Tangaza mnyama")).navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(language.text("Cancel", "Ghairi")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button(language.text("Save", "Hifadhi"), action: save).fontWeight(.semibold).disabled(eligible.isEmpty) }
            }
    }
    private func save() {
        do {
            guard let pigID, let price = Int64(amount.trimmingCharacters(in: .whitespacesAndNewlines)) else { throw FarmError.invalidListing }
            try store.addListing(AnimalListing(pigID: pigID, priceTZS: price, description: description))
            dismiss()
        } catch { self.error = error.localizedDescription }
    }
}

struct DemoCheckoutView: View {
    @Environment(\.demoLanguage) private var language
    @Environment(FarmStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Binding var quantities: [String: Int]
    @State private var error: String?
    @State private var confirm = false
    private var lines: [MarketOrderLine]? { try? store.herd.orderPreview(quantities: quantities) }
    var body: some View {
        List {
            Section(language.text("Cart", "Kikapu")) {
                if quantities.isEmpty { Text("Cart is empty").foregroundStyle(.secondary) }
                ForEach(quantities.keys.sorted(), id: \.self) { id in
                    if let product = MarketProduct.catalog.first(where: { $0.id == id }) {
                        VStack(alignment: .leading, spacing: 7) {
                            Text(product.name).font(.headline)
                            LabeledContent("Quantity", value: String(quantities[id, default: 0]))
                            LabeledContent("Unit price", value: product.priceTZS.formatted() + " TZS")
                            Button(language.text("Remove", "Ondoa"), role: .destructive) { quantities.removeValue(forKey: id) }.buttonStyle(.borderless)
                        }
                    }
                }
            }
            if let lines {
                Section(language.text("Order summary", "Muhtasari wa oda")) {
                    LabeledContent("Subtotal (TZS)", value: lines.reduce(Decimal.zero) { $0 + $1.total }.formatted())
                    LabeledContent("Shipping / tax", value: "Not simulated")
                    LabeledContent("Demo total (TZS)", value: lines.reduce(Decimal.zero) { $0 + $1.total }.formatted()).fontWeight(.semibold)
                }
                Section { Button("Place demo order") { confirm = true } }
            } else if !quantities.isEmpty {
                Text("Cart is unavailable. Remove items and check current stock.").foregroundStyle(.secondary)
            }
            Section { Text("No money is collected, no shipment is arranged, and no financial record is created.").font(.caption).foregroundStyle(.secondary) }
            if let error { Text(error).foregroundStyle(.red) }
        }.navigationTitle(language.text("Demo checkout", "Malipo ya majaribio")).navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button(language.text("Done", "Maliza")) { dismiss() } } }
            .confirmationDialog("Save simulated order?", isPresented: $confirm, titleVisibility: .visible) {
                Button("Confirm demo order", action: place)
                Button(language.text("Cancel", "Ghairi"), role: .cancel) {}
            }
    }
    private func place() {
        do {
            try store.placeDemoOrder(quantities: quantities)
            quantities.removeAll()
            dismiss()
        } catch { self.error = error.localizedDescription }
    }
}

struct DemoOrderHistoryView: View {
    @Environment(\.demoLanguage) private var language
    @Environment(FarmStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        List {
            if store.herd.marketOrders.isEmpty { ContentUnavailableView("No demo orders", systemImage: "cart") }
            ForEach(Array(store.herd.marketOrders.reversed())) { order in
                Section {
                    ForEach(order.lines) { line in
                        VStack(alignment: .leading, spacing: 5) {
                            Text(line.name).font(.headline)
                            LabeledContent("\(line.quantity) × \(line.unitPriceTZS.formatted()) TZS", value: line.total.formatted() + " TZS")
                        }.font(.subheadline)
                    }
                    LabeledContent("Demo total", value: order.total.formatted() + " TZS").fontWeight(.semibold)
                } header: {
                    Text(order.date.formatted(date: .abbreviated, time: .shortened) + " · Simulated")
                }
            }
        }.navigationTitle(language.text("Demo orders", "Oda za majaribio")).navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button(language.text("Done", "Maliza")) { dismiss() } } }
    }
}


