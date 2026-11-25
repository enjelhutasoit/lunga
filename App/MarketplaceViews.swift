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
    private enum Mode: Hashable { case sell, buy }
    private enum ListingFilter: Hashable { case all, available, unavailable }
    private enum ListingSort: String, CaseIterable, Hashable { case newest = "Newest", priceLow = "Lowest price", priceHigh = "Highest price" }
    @State private var mode: Mode = .sell
    @State private var listingFilter: ListingFilter = .all
    @State private var listingSort: ListingSort = .newest
    @State private var query = ""
    @State private var quantities: [String: Int] = [:]
    @State private var checkout = false
    @State private var addListing = false
    @State private var showOrders = false

    private var products: [MarketProduct] {
        let term = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return MarketProduct.catalog.filter { term.isEmpty || $0.name.localizedCaseInsensitiveContains(term) || $0.category.localizedCaseInsensitiveContains(term) }
    }

    private var listings: [AnimalListing] {
        let available = Set(store.herd.availableListings.map(\.id))
        let items = store.herd.listings.filter { item in
            switch listingFilter {
            case .all: return true
            case .available: return available.contains(item.id)
            case .unavailable: return !available.contains(item.id)
            }
        }
        return items.sorted {
            switch listingSort {
            case .newest: return $0.date == $1.date ? $0.id.uuidString < $1.id.uuidString : $0.date > $1.date
            case .priceLow: return $0.priceTZS == $1.priceTZS ? $0.id.uuidString < $1.id.uuidString : $0.priceTZS < $1.priceTZS
            case .priceHigh: return $0.priceTZS == $1.priceTZS ? $0.id.uuidString < $1.id.uuidString : $0.priceTZS > $1.priceTZS
            }
        }
    }
    private var salesTotal: Decimal {
        store.herd.farms.reduce(Decimal.zero) { $0 + store.herd.statistics(for: $1.id).totalSalesTZS }
    }
    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                modeButton(.sell, language.text("SELL", "UZA"))
                modeButton(.buy, language.text("BUY", "NUNUA"))
            }.background(Palette.hero)
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    if mode == .sell { sellContent } else { buyContent }
                    Text("Local simulation only — no real marketplace or payments.")
                        .font(.caption).foregroundStyle(.secondary)
                }.padding(14)
            }
        }.background(Palette.background)
            .navigationTitle(language.text("Marketplace", "Soko")).navigationBarTitleDisplayMode(.inline).toolbar(.visible, for: .navigationBar)
            .toolbar(.visible, for: .navigationBar).toolbar(.hidden, for: .tabBar)
            .safeAreaInset(edge: .bottom) {
                if mode == .sell {
                    Button { addListing = true } label: {
                        VStack(spacing: 5) {
                            Image(systemName: "plus").font(.title2.weight(.semibold)).foregroundStyle(.white)
                                .frame(width: 52, height: 52).background(Palette.action, in: Circle())
                            Text(language.text("List Product", "Tangaza bidhaa")).font(.caption.weight(.medium))
                        }.frame(maxWidth: .infinity).padding(.vertical, 8)
                    }.buttonStyle(.plain).background(Palette.background)
                } else {
                    Button { checkout = true } label: {
                        ReferenceCTA(title: "Cart (\(quantities.values.reduce(0, +)))", icon: "cart")
                    }.buttonStyle(.plain).disabled(quantities.isEmpty).opacity(quantities.isEmpty ? 0.5 : 1)
                        .padding(.horizontal, 16).padding(.vertical, 10).background(Palette.background)
                }
            }
            .sheet(isPresented: $checkout) {
                NavigationStack { DemoCheckoutView(quantities: $quantities) }
                    .presentationDetents([.large]).presentationCornerRadius(24).presentationDragIndicator(.visible)
            }
            .sheet(isPresented: $addListing) { NavigationStack { AnimalListingForm() } }
            .sheet(isPresented: $showOrders) { NavigationStack { DemoOrderHistoryView() } }
    }
    private func modeButton(_ value: Mode, _ title: String) -> some View {
        Button { mode = value } label: {
            VStack(spacing: 10) {
                Text(title).font(.subheadline.weight(.semibold)).tracking(1)
                    .foregroundStyle(mode == value ? Color.white : Color.white.opacity(0.75))
                Rectangle().fill(mode == value ? Color.white : Color.clear).frame(height: 2)
            }.frame(maxWidth: .infinity).padding(.top, 12)
        }.buttonStyle(.plain).accessibilityAddTraits(mode == value ? [.isSelected] : [])
    }
    private var sellContent: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("TRANSACTION LOGS").font(.subheadline.bold()).foregroundStyle(.secondary)
            ReferenceCard {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 10) {
                        ReferenceIcons.image("ReferenceWalletIcon", fallback: "wallet.bifold").resizable().scaledToFit().frame(width: 30, height: 30).foregroundStyle(.secondary).accessibilityHidden(true)
                        saleTotalLabel
                        Spacer(minLength: 8)
                        salesHistoryLink
                    }
                    VStack(alignment: .leading, spacing: 12) { saleTotalLabel; salesHistoryLink }
                }
            }
            HStack {
                Text("MY LISTINGS").font(.subheadline.bold()).foregroundStyle(.secondary)
                Spacer()
                Menu {
                    ForEach(ListingSort.allCases, id: \.self) { item in
                        Button { listingSort = item } label: {
                            if listingSort == item { Label(item.rawValue, systemImage: "checkmark") }
                            else { Text(item.rawValue) }
                        }
                    }
                } label: {
                    Label { Text("Filter") } icon: { ReferenceIcons.image("ReferenceFilterIcon", fallback: "line.3.horizontal.decrease") }
                        .font(.subheadline).padding(.horizontal, 18).padding(.vertical, 9)
                        .background(Palette.card, in: Capsule())
                }.buttonStyle(.plain)
            }
            VStack(spacing: 0) {
                ReferenceTabStrip(items: [(.all, "All"), (.available, "Available"), (.unavailable, "Unavailable")], selection: $listingFilter)
                if listings.isEmpty {
                    Text("No local listings").font(.subheadline).foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity).padding(30)
                }
                ForEach(listings) { listing in
                    if let pig = store.herd.pigs.first(where: { $0.id == listing.pigID }) {
                        NavigationLink { PigDetail(id: pig.id) } label: {
                            HStack(alignment: .top, spacing: 10) {
                                ReferenceArtwork(name: "ReferencePigThumbnail", fallback: "tag.fill", fill: true)
                                    .frame(width: 70, height: 70).clipShape(RoundedRectangle(cornerRadius: 8)).accessibilityHidden(true)
                                VStack(alignment: .leading, spacing: 6) {
                                    Text("Pig ID - " + pig.tag).font(.subheadline.bold())
                                    Text("Tsh " + listing.priceTZS.formatted()).font(.subheadline.weight(.semibold))
                                    Label(pig.status == .active ? "Stock: 1" : "Stock: 0", systemImage: "checkmark.circle.fill").font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer(minLength: 4)
                                Text(pig.status == .active ? "Local draft" : "Unavailable").font(.caption.weight(.semibold))
                                    .foregroundStyle(pig.status == .active ? Palette.green : Color.secondary)
                            }.padding(12)
                        }.buttonStyle(.plain)
                        Divider()
                    }
                }
                NavigationLink { MyAnimalListingsView() } label: {
                    Text("Manage listings").font(.subheadline.weight(.semibold)).frame(maxWidth: .infinity).padding(12)
                }
            }.background(Palette.card, in: RoundedRectangle(cornerRadius: 22)).clipShape(RoundedRectangle(cornerRadius: 22))
            Text("Transaction total is recorded animal sales, not listing revenue. No approval service is connected.")
                .font(.caption).foregroundStyle(.secondary)
        }
    }
    private var saleTotalLabel: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text("Total Amount").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
            Text("TSH " + salesTotal.formatted()).font(.headline).foregroundStyle(Palette.green)
        }
    }
    private var salesHistoryLink: some View {
        NavigationLink { MarketSalesHistoryView() } label: {
            Text("VIEW HISTORY").font(.caption.weight(.semibold)).padding(.horizontal, 12).padding(.vertical, 13)
                .foregroundStyle(Palette.green)
                .overlay(RoundedRectangle(cornerRadius: 5).stroke(Palette.farmAccent, lineWidth: 1.5))
        }.buttonStyle(.plain)
    }
    private var buyContent: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("PRODUCT CATALOG").font(.subheadline.bold()).foregroundStyle(.secondary)
                Spacer()
                Button("Order history") { showOrders = true }.font(.subheadline)
            }
            ReferenceCard {
                HStack {
                    Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                    TextField("Search sample products", text: $query)
                }
            }
            if products.isEmpty { Text("No matching products").foregroundStyle(.secondary) }
            ForEach(products) { product in
                ReferenceCard {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(spacing: 12) {
                            Image(systemName: product.symbol).font(.title2).foregroundStyle(Palette.ink)
                                .frame(width: 58, height: 58).background(Palette.lime, in: RoundedRectangle(cornerRadius: 12)).accessibilityHidden(true)
                            VStack(alignment: .leading, spacing: 5) {
                                Text(product.name).font(.headline)
                                Text(product.category).font(.caption).foregroundStyle(.secondary)
                                Text("Tsh " + product.priceTZS.formatted()).font(.subheadline.bold())
                                Text("Stock: \(store.herd.availableStock(for: product))").font(.caption).foregroundStyle(.secondary)
                            }
                        }
                        HStack {
                            Text("Quantity").font(.subheadline)
                            Spacer()
                            quantityButton("minus", label: "Remove one " + product.name, disabled: quantities[product.id, default: 0] == 0) {
                                setQuantity(max(0, quantities[product.id, default: 0] - 1), for: product.id)
                            }
                            Text(quantities[product.id, default: 0].formatted()).font(.headline.monospacedDigit())
                            quantityButton("plus", label: "Add one " + product.name, disabled: quantities[product.id, default: 0] >= store.herd.availableStock(for: product)) {
                                setQuantity(quantities[product.id, default: 0] + 1, for: product.id)
                            }
                        }
                    }
                }
            }
        }
    }
    private func quantityButton(_ icon: String, label: String, disabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon).font(.headline).foregroundStyle(.black.opacity(0.7))
                .frame(width: 44, height: 44).background(Palette.yellow, in: Circle())
        }.buttonStyle(.plain).disabled(disabled).opacity(disabled ? 0.45 : 1).accessibilityLabel(label)
    }
    private func setQuantity(_ quantity: Int, for id: String) {
        if quantity > 0 { quantities[id] = quantity } else { quantities.removeValue(forKey: id) }
    }
}

struct MarketSalesHistoryView: View {
    @Environment(FarmStore.self) private var store
    var body: some View {
        List {
            let animals = store.herd.records(status: .sold).sorted { ($0.disposition?.date ?? .distantPast) > ($1.disposition?.date ?? .distantPast) }
            if animals.isEmpty { ContentUnavailableView("No recorded sales", systemImage: "banknote") }
            ForEach(animals) { pig in
                if let record = pig.disposition {
                    NavigationLink { PigDetail(id: pig.id) } label: {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(pig.tag).font(.headline)
                            DispositionRow(record: record)
                        }
                    }
                }
            }
        }.navigationTitle("Sales history").navigationBarTitleDisplayMode(.inline).toolbar(.visible, for: .navigationBar)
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
        }.navigationTitle(language.text("My listings", "Matangazo yangu")).navigationBarTitleDisplayMode(.inline).toolbar(.visible, for: .navigationBar)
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
        }.navigationTitle(language.text("List animal", "Tangaza mnyama")).navigationBarTitleDisplayMode(.inline).toolbar(.visible, for: .navigationBar)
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
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                ReferenceCard {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Order details").font(.headline)
                        if quantities.isEmpty { Text("Cart is empty").foregroundStyle(.secondary) }
                        ForEach(quantities.keys.sorted(), id: \.self) { id in
                            if let product = MarketProduct.catalog.first(where: { $0.id == id }) {
                                VStack(alignment: .leading, spacing: 9) {
                                    HStack {
                                        Text("Stock").foregroundStyle(.secondary)
                                        Spacer()
                                        quantityControl("minus", disabled: quantities[id, default: 0] <= 0) {
                                            let value = quantities[id, default: 0] - 1
                                            if value <= 0 { quantities.removeValue(forKey: id) } else { quantities[id] = value }
                                        }
                                        Text(quantities[id, default: 0].formatted()).font(.headline.monospacedDigit())
                                        quantityControl("plus", disabled: quantities[id, default: 0] >= store.herd.availableStock(for: product)) {
                                            quantities[id, default: 0] += 1
                                        }
                                    }
                                    HStack {
                                        Text(product.name).font(.headline)
                                        Spacer()
                                        Image(systemName: product.symbol).font(.title2).foregroundStyle(Palette.green).accessibilityHidden(true)
                                    }
                                    LabeledContent("Product Type", value: product.category)
                                    LabeledContent("Product Price", value: "Tsh " + product.priceTZS.formatted())
                                    LabeledContent("Stock Available", value: store.herd.availableStock(for: product).formatted())
                                    Button(language.text("Remove", "Ondoa"), role: .destructive) { quantities.removeValue(forKey: id) }.buttonStyle(.plain)
                                    Divider()
                                }.font(.subheadline)
                            }
                        }
                        Text("Payment Method").font(.headline)
                        Label("Simulation only — no payment collected", systemImage: "checkmark.circle.fill")
                            .foregroundStyle(Palette.green).font(.subheadline)
                        Divider()
                        Text("Order Info").font(.headline)
                        if let lines {
                            let total = lines.reduce(Decimal.zero) { $0 + $1.total }
                            LabeledContent("Subtotal", value: "Tsh " + total.formatted())
                            LabeledContent("Shipping cost", value: "Not simulated")
                            LabeledContent("VAT", value: "Not simulated")
                            LabeledContent("Total", value: "Tsh " + total.formatted()).fontWeight(.semibold)
                        } else if !quantities.isEmpty {
                            Text("Cart is unavailable. Remove items and check current stock.").foregroundStyle(.secondary)
                        }
                        Text("No money is collected, no shipment is arranged, and no financial record is created.")
                            .font(.caption).foregroundStyle(.secondary)
                        if let error { Text(error).foregroundStyle(.red) }
                    }.font(.subheadline)
                }
            }.padding(12)
        }.background(Palette.background)
            .navigationTitle(language.text("Demo checkout", "Malipo ya majaribio")).navigationBarTitleDisplayMode(.inline).toolbar(.visible, for: .navigationBar)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button(language.text("Done", "Maliza")) { dismiss() } } }
            .safeAreaInset(edge: .bottom) {
                Button { confirm = true } label: { ReferenceCTA(title: "Place Demo Order", icon: "cart") }
                    .buttonStyle(.plain).disabled(lines == nil).opacity(lines == nil ? 0.5 : 1)
                    .padding(.horizontal, 16).padding(.vertical, 10).background(Palette.background)
            }
            .confirmationDialog("Save simulated order?", isPresented: $confirm, titleVisibility: .visible) {
                Button("Confirm demo order", action: place)
                Button(language.text("Cancel", "Ghairi"), role: .cancel) {}
            }
    }
    private func quantityControl(_ icon: String, disabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon).font(.headline).foregroundStyle(.black.opacity(0.7))
                .frame(width: 44, height: 44).background(Palette.yellow, in: Circle())
        }.buttonStyle(.plain).disabled(disabled).opacity(disabled ? 0.45 : 1)
            .accessibilityLabel(icon == "plus" ? "Increase quantity" : "Decrease quantity")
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
        }.navigationTitle(language.text("Demo orders", "Oda za majaribio")).navigationBarTitleDisplayMode(.inline).toolbar(.visible, for: .navigationBar)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button(language.text("Done", "Maliza")) { dismiss() } } }
    }
}


