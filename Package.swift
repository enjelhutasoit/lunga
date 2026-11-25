// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "FarmCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [.library(name: "FarmCore", targets: ["FarmCore"])],
    targets: [
        .target(
            name: "FarmCore",
            path: "App",
            exclude: ["PigFarmApp.swift","FarmStore.swift","SharedUI.swift","AnimalRecordsViews.swift","AnimalHealthViews.swift","ReproductionViews.swift","FarmManagementViews.swift","GrowthViews.swift","DispositionViews.swift","AnimalQRViews.swift","FarmFinanceViews.swift","MarketplaceViews.swift","DemoSessionViews.swift","LivestockProcedureViews.swift","FarmReminderViews.swift","ReferenceAssets.xcassets"],
            sources: ["HealthModels.swift","ReproductionModels.swift","FarmModels.swift","FarmErrors.swift","FinanceModels.swift","MarketplaceModels.swift","DemoPreferences.swift","FarmCore.swift", "LocalJSONStorage.swift", "AnimalIdentityValidation.swift"]
        ),
        .testTarget(name: "FarmCoreTests", dependencies: ["FarmCore"])
    ]
)
