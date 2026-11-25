import XCTest
@testable import FarmCore

final class MarketplaceTests: XCTestCase {
    func testListingCreationRemovalAndPersistence() throws {
        var herd = Herd.sample
        let listing = AnimalListing(pigID: herd.pigs[0].id, priceTZS: 200_000, description: " Demo animal ")
        try herd.addListing(listing)
        XCTAssertEqual(herd.availableListings.count, 1)
        XCTAssertEqual(herd.listings.first?.description, "Demo animal")
        XCTAssertEqual(try JSONDecoder().decode(Herd.self, from: JSONEncoder().encode(herd)), herd)
        try herd.removeListing(id: listing.id)
        XCTAssertTrue(herd.listings.isEmpty)
        try herd.addListing(listing)
        XCTAssertEqual(herd.availableListings.count, 1)
    }

    func testListingValidationLeavesHerdUnchanged() throws {
        var herd = Herd.sample
        let id = herd.pigs[0].id
        let listing = AnimalListing(pigID: id, priceTZS: 100, description: "Demo")
        try herd.addListing(listing)
        let original = herd
        XCTAssertThrowsError(try herd.addListing(AnimalListing(pigID: id, priceTZS: 100, description: "Demo"))) { XCTAssertEqual($0 as? FarmError, .duplicateListing) }
        XCTAssertThrowsError(try herd.addListing(AnimalListing(pigID: herd.pigs[1].id, priceTZS: 0, description: "Demo"))) { XCTAssertEqual($0 as? FarmError, .invalidListing) }
        XCTAssertThrowsError(try herd.addListing(AnimalListing(pigID: herd.pigs[1].id, priceTZS: 100, description: " "))) { XCTAssertEqual($0 as? FarmError, .invalidListing) }
        XCTAssertThrowsError(try herd.addListing(AnimalListing(pigID: UUID(), priceTZS: 100, description: "Demo"))) { XCTAssertEqual($0 as? FarmError, .missingPig) }
        XCTAssertThrowsError(try herd.removeListing(id: UUID())) { XCTAssertEqual($0 as? FarmError, .missingListing) }
        XCTAssertEqual(herd, original)
    }

    func testDisposedAnimalsDisappearFromAvailableListings() throws {
        var herd = Herd.sample
        let id = herd.pigs[0].id
        try herd.addListing(AnimalListing(pigID: id, priceTZS: 200_000, description: "Demo"))
        try herd.recordDisposition(pigID: id, disposition: AnimalDisposition(date: .now, details: .sale(amountTZS: 200_000, reason: "Demo", details: nil, buyerName: nil, buyerPhone: nil)))
        XCTAssertTrue(herd.availableListings.isEmpty)
        XCTAssertEqual(herd.listings.count, 1)
        let original = herd
        XCTAssertThrowsError(try herd.addListing(AnimalListing(pigID: id, priceTZS: 100, description: "Demo"))) { XCTAssertEqual($0 as? FarmError, .inactiveAnimal) }
        XCTAssertEqual(herd, original)
    }

    func testDemoOrderSnapshotsPricesStockAndDoesNotAffectFinances() throws {
        var herd = Herd.sample
        let originalPigs = herd.pigs
        let originalCosts = herd.costs
        let feed = try XCTUnwrap(MarketProduct.catalog.first { $0.id == "feed" })
        let feeder = try XCTUnwrap(MarketProduct.catalog.first { $0.id == "feeder" })
        let quantities = [feed.id: 2, feeder.id: 1]
        let lines = try herd.orderPreview(quantities: quantities)
        XCTAssertEqual(lines.map(\.productID), ["feed", "feeder"])
        XCTAssertEqual(lines.reduce(Decimal.zero) { $0 + $1.total }, Decimal(105_000))
        XCTAssertTrue(herd.marketOrders.isEmpty)
        try herd.placeDemoOrder(quantities: quantities)
        let order = try XCTUnwrap(herd.marketOrders.first)
        XCTAssertEqual(order.lines, lines)
        XCTAssertEqual(order.total, Decimal(105_000))
        XCTAssertEqual(herd.availableStock(for: feed), feed.stock - 2)
        XCTAssertEqual(herd.availableStock(for: feeder), feeder.stock - 1)
        XCTAssertEqual(herd.pigs, originalPigs)
        XCTAssertEqual(herd.costs, originalCosts)
        XCTAssertEqual(try JSONDecoder().decode(Herd.self, from: JSONEncoder().encode(herd)), herd)
    }

    func testInvalidOrOversizedOrdersAreAtomic() throws {
        var herd = Herd.sample
        let product = try XCTUnwrap(MarketProduct.catalog.first)
        try herd.placeDemoOrder(quantities: [product.id: product.stock])
        let original = herd
        XCTAssertEqual(herd.availableStock(for: product), 0)
        XCTAssertThrowsError(try herd.placeDemoOrder(quantities: [product.id: 1])) { XCTAssertEqual($0 as? FarmError, .insufficientStock) }
        XCTAssertThrowsError(try herd.placeDemoOrder(quantities: [:])) { XCTAssertEqual($0 as? FarmError, .invalidOrder) }
        XCTAssertThrowsError(try herd.placeDemoOrder(quantities: [product.id: -1])) { XCTAssertEqual($0 as? FarmError, .invalidOrder) }
        XCTAssertThrowsError(try herd.placeDemoOrder(quantities: ["unknown": 1])) { XCTAssertEqual($0 as? FarmError, .invalidOrder) }
        XCTAssertEqual(herd, original)
    }

    func testLegacyHerdHasEmptyMarketplaceAndFullSampleStock() throws {
        let herd = try JSONDecoder().decode(Herd.self, from: Data(#"{"pigs":[]}"#.utf8))
        XCTAssertTrue(herd.listings.isEmpty)
        XCTAssertTrue(herd.marketOrders.isEmpty)
        for product in MarketProduct.catalog {
            XCTAssertEqual(herd.availableStock(for: product), product.stock)
        }
    }
}
