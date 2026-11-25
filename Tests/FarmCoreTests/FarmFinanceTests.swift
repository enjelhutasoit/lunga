import XCTest
@testable import FarmCore

final class FarmFinanceTests: XCTestCase {
    private var calendar: Calendar {
        var value = Calendar(identifier: .gregorian)
        value.timeZone = TimeZone(secondsFromGMT: 0)!
        return value
    }
    private let day = Date(timeIntervalSince1970: 1_735_689_600)
    private func cost(_ amount: Int64, kind: FarmCostKind = .purchase, farmID: UUID = Farm.demo.id, date: Date? = nil) -> FarmCost {
        FarmCost(farmID: farmID, date: date ?? day, kind: kind, description: " Demo cost ", amountTZS: amount, supplier: " Supplier ", notes: " ")
    }
    func testCostPersistenceAndNormalization() throws {
        var herd = Herd.sample
        try herd.recordCost(cost(20_000))
        let entry = try XCTUnwrap(herd.costs.first)
        XCTAssertEqual(entry.description, "Demo cost")
        XCTAssertEqual(entry.supplier, "Supplier")
        XCTAssertNil(entry.notes)
        XCTAssertEqual(try JSONDecoder().decode(Herd.self, from: JSONEncoder().encode(herd)), herd)
    }
    func testInvalidAndDuplicateCostsAreAtomic() throws {
        var herd = Herd.sample
        let valid = cost(10)
        try herd.recordCost(valid)
        let original = herd
        var blank = cost(10)
        blank.description = " "
        let cases: [(FarmCost, FarmError)] = [
            (valid, .duplicateCost),
            (cost(0), .invalidFarmCost),
            (cost(-1), .invalidFarmCost),
            (blank, .invalidFarmCost),
            (cost(10, farmID: UUID()), .missingFarm),
            (cost(10, date: day.addingTimeInterval(86_400)), .futureDate)
        ]
        for (record, expected) in cases {
            XCTAssertThrowsError(try herd.recordCost(record, now: day)) { XCTAssertEqual($0 as? FarmError, expected) }
            XCTAssertEqual(herd, original)
        }
    }
    func testFinancialReportCombinesSalesAndCostsWithoutDoubleCounting() throws {
        var herd = Herd(pigs: [Pig(tag: "PG-01", breed: "Duroc", sex: .female, birthDate: day.addingTimeInterval(-86_400), weight: 10)])
        let pig = try XCTUnwrap(herd.pigs.first)
        try herd.recordDisposition(pigID: pig.id, disposition: AnimalDisposition(date: day, details: .sale(amountTZS: 100_000, reason: "Demo", details: nil, buyerName: nil, buyerPhone: nil)), now: day, calendar: calendar)
        try herd.recordCost(cost(30_000), now: day)
        try herd.recordCost(cost(10_000, kind: .expense), now: day)
        let report = try herd.financialReport(farmID: Farm.demo.id, start: day, end: day, calendar: calendar)
        XCTAssertEqual(report.sales, Decimal(100_000))
        XCTAssertEqual(report.purchases, Decimal(30_000))
        XCTAssertEqual(report.expenses, Decimal(10_000))
        XCTAssertEqual(report.totalCosts, Decimal(40_000))
        XCTAssertEqual(report.recordedBalance, Decimal(60_000))
        XCTAssertEqual(report.entries.count, 3)
    }
    func testReportIsFarmScopedAndIncludesEntireEndDay() throws {
        var herd = Herd.sample
        let other = Farm(name: "Other", type: "Pig farming", country: "Tanzania", region: "Demo", location: "Demo", employees: 0)
        try herd.addFarm(other)
        try herd.recordCost(cost(10, date: day.addingTimeInterval(-1)))
        try herd.recordCost(cost(20, date: day))
        try herd.recordCost(cost(30, date: day.addingTimeInterval(86_399)))
        try herd.recordCost(cost(40, date: day.addingTimeInterval(86_400)))
        try herd.recordCost(cost(50, farmID: other.id))
        let report = try herd.financialReport(farmID: Farm.demo.id, start: day, end: day, calendar: calendar)
        XCTAssertEqual(report.purchases, Decimal(50))
        XCTAssertEqual(report.entries.map(\.amountTZS), [30, 20])
        let otherReport = try herd.financialReport(farmID: other.id, start: day, end: day, calendar: calendar)
        XCTAssertEqual(otherReport.entries.count, 1)
        XCTAssertEqual(otherReport.purchases, Decimal(50))
    }
    func testEmptyLegacyReportAndInvalidPeriod() throws {
        let herd = try JSONDecoder().decode(Herd.self, from: Data(#"{"pigs":[]}"#.utf8))
        XCTAssertTrue(herd.costs.isEmpty)
        let report = try herd.financialReport(farmID: Farm.demo.id, start: day, end: day, calendar: calendar)
        XCTAssertEqual(report.recordedBalance, .zero)
        XCTAssertTrue(report.entries.isEmpty)
        XCTAssertThrowsError(try herd.financialReport(farmID: Farm.demo.id, start: day.addingTimeInterval(86_400), end: day, calendar: calendar)) { XCTAssertEqual($0 as? FarmError, .invalidReportPeriod) }
        XCTAssertThrowsError(try herd.financialReport(farmID: UUID(), start: day, end: day, calendar: calendar)) { XCTAssertEqual($0 as? FarmError, .missingFarm) }
    }
    func testLargeCostsDoNotOverflowIntegerTotals() throws {
        var herd = Herd.sample
        try herd.recordCost(cost(Int64.max))
        try herd.recordCost(cost(Int64.max, kind: .expense))
        let report = try herd.financialReport(farmID: Farm.demo.id, start: day, end: day, calendar: calendar)
        let total = Decimal(Int64.max) * Decimal(2)
        XCTAssertEqual(report.totalCosts, total)
        XCTAssertEqual(report.recordedBalance, -total)
    }
}
