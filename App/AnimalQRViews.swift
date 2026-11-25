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

struct AnimalQRView: View {
    @Environment(\.demoLanguage) private var language
    let pig: Pig
    private var payload: String { AnimalQR.payload(for: pig.id) }
    private var image: UIImage? {
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(payload.utf8)
        filter.correctionLevel = "M"
        guard let output = filter.outputImage?.transformed(by: CGAffineTransform(scaleX: 10, y: 10)),
              let cgImage = CIContext().createCGImage(output, from: output.extent) else { return nil }
        return UIImage(cgImage: cgImage)
    }
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                Text(pig.tag).font(.title.bold())
                if let image {
                    Image(uiImage: image).interpolation(.none).resizable().scaledToFit()
                        .frame(maxWidth: 240).padding(24).background(.white)
                        .accessibilityLabel("QR code for animal " + pig.tag)
                } else { Text("QR code unavailable").foregroundStyle(.secondary) }
                Text(payload).font(.caption.monospaced()).textSelection(.enabled)
                ShareLink(item: payload) { Label("Share identifier", systemImage: "square.and.arrow.up") }
                Text("The code contains only a local record identifier. It works when the corresponding record exists on the receiving device; Android QR compatibility is not established.")
                    .font(.caption).foregroundStyle(.secondary)
            }.padding(24)
        }.scrollContentBackground(.hidden).background(Palette.background).navigationTitle(language.text("Animal QR code", "Msimbo wa QR wa mnyama")).navigationBarTitleDisplayMode(.inline).toolbar(.visible, for: .navigationBar)
    }
}

struct AnimalLookupView: View {
    @Environment(\.demoLanguage) private var language
    @Environment(FarmStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var payload = ""
    @State private var lookupPayload: String?
    @State private var camera = false
    @State private var cameraError: String?
    var body: some View {
        Form {
            Section("QR identifier") {
                TextField("Paste local QR identifier", text: Binding(get: { payload }, set: { payload = $0; lookupPayload = nil })).textInputAutocapitalization(.never).autocorrectionDisabled()
                Button(language.text("Find animal", "Tafuta mnyama")) { lookupPayload = payload }
                Button { requestCamera() } label: { Label("Scan QR with camera", systemImage: "qrcode.viewfinder") }
                if let cameraError { Text(cameraError).font(.caption).foregroundStyle(.secondary) }
            }
            if let lookupPayload {
                Section("Result") {
                    if let pig = store.herd.animal(forQR: lookupPayload) {
                        NavigationLink { PigDetail(id: pig.id) } label: { LabeledContent(pig.tag, value: pig.status.rawValue) }
                    } else { Text("No matching local animal. Check the QR identifier.").foregroundStyle(.secondary) }
                }
            }
        }.scrollContentBackground(.hidden).background(Palette.background).navigationTitle(language.text("Animal lookup", "Tafuta mnyama")).navigationBarTitleDisplayMode(.inline).toolbar(.visible, for: .navigationBar)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button(language.text("Done", "Maliza")) { dismiss() } } }
            .sheet(isPresented: $camera) {
                NavigationStack {
                    LocalQRScanner { code in
                        payload = code
                        lookupPayload = code
                        camera = false
                    } onError: { message in
                        cameraError = message
                        camera = false
                    }
                    .navigationTitle(language.text("Scan QR", "Changanua QR")).navigationBarTitleDisplayMode(.inline).toolbar(.visible, for: .navigationBar)
                    .toolbar { ToolbarItem(placement: .cancellationAction) { Button(language.text("Cancel", "Ghairi")) { camera = false } } }
                }
            }
    }
    private func requestCamera() {
        guard DataScannerViewController.isSupported else {
            cameraError = "Camera scanning is unsupported here. Paste the identifier instead."
            return
        }
        Task { @MainActor in
            let allowed: Bool
            switch AVCaptureDevice.authorizationStatus(for: .video) {
            case .authorized: allowed = true
            case .notDetermined: allowed = await AVCaptureDevice.requestAccess(for: .video)
            default: allowed = false
            }
            guard allowed, DataScannerViewController.isAvailable else {
                cameraError = "Camera unavailable or permission denied. Paste the identifier instead."
                return
            }
            cameraError = nil
            camera = true
        }
    }
}

struct LocalQRScanner: UIViewControllerRepresentable {
    let onCode: (String) -> Void
    let onError: (String) -> Void
    func makeCoordinator() -> Coordinator { Coordinator(parent: self) }
    func makeUIViewController(context: Context) -> DataScannerViewController {
        let scanner = DataScannerViewController(recognizedDataTypes: [.barcode(symbologies: [.qr])], qualityLevel: .balanced, recognizesMultipleItems: false, isHighFrameRateTrackingEnabled: false, isHighlightingEnabled: true)
        scanner.delegate = context.coordinator
        do { try scanner.startScanning() }
        catch { let message = error.localizedDescription; Task { @MainActor in onError(message) } }
        return scanner
    }
    func updateUIViewController(_ uiViewController: DataScannerViewController, context: Context) {}
    static func dismantleUIViewController(_ uiViewController: DataScannerViewController, coordinator: Coordinator) { uiViewController.stopScanning() }

    final class Coordinator: NSObject, DataScannerViewControllerDelegate {
        let parent: LocalQRScanner
        private var completed = false
        init(parent: LocalQRScanner) { self.parent = parent }
        func dataScanner(_ dataScanner: DataScannerViewController, didAdd addedItems: [RecognizedItem], allItems: [RecognizedItem]) {
            guard !completed else { return }
            for item in addedItems {
                if case .barcode(let barcode) = item, let value = barcode.payloadStringValue {
                    completed = true
                    dataScanner.stopScanning()
                    parent.onCode(value)
                    return
                }
            }
        }
        func dataScanner(_ dataScanner: DataScannerViewController, becameUnavailableWithError error: DataScannerViewController.ScanningUnavailable) {
            guard !completed else { return }
            completed = true
            parent.onError("Camera scanning became unavailable. Paste the identifier instead.")
        }
    }
}


