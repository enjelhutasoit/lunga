import Foundation

struct AnimalListing: Identifiable, Codable, Equatable, Sendable {
    var id = UUID()
    var pigID: UUID
    var priceTZS: Int64
    var description: String
    var date: Date = .now
}

struct MarketProduct: Identifiable, Equatable, Sendable {
    let id: String
    let name: String
    let category: String
    let priceTZS: Int64
    let stock: Int
    let symbol: String

    static let catalog = [
        MarketProduct(id: "feed", name: "Sample pig feed", category: "Feed", priceTZS: 30_000, stock: 20, symbol: "shippingbox"),
        MarketProduct(id: "feeder", name: "Sample feed trough", category: "Equipment", priceTZS: 45_000, stock: 8, symbol: "tray"),
        MarketProduct(id: "waterer", name: "Sample water container", category: "Equipment", priceTZS: 25_000, stock: 12, symbol: "drop"),
        MarketProduct(id: "bedding", name: "Sample bedding", category: "Supplies", priceTZS: 15_000, stock: 16, symbol: "leaf")
    ]
}

struct MarketOrderLine: Codable, Equatable, Sendable, Identifiable {
    let productID: String
    let name: String
    let quantity: Int
    let unitPriceTZS: Int64
    var id: String { productID }
    var total: Decimal { Decimal(quantity) * Decimal(unitPriceTZS) }
}

struct MarketOrder: Identifiable, Codable, Equatable, Sendable {
    var id = UUID()
    let date: Date
    let lines: [MarketOrderLine]
    var total: Decimal { lines.reduce(Decimal.zero) { $0 + $1.total } }
}

