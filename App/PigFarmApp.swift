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

@main struct PigFarmApp: App {
    @State private var store = FarmStore()
    init() { ReferenceAppearance.install() }
    var body: some Scene {
        WindowGroup {
            DemoSessionRoot().environment(store).tint(Palette.green)
        }
    }
}
