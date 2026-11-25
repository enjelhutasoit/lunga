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

private struct DemoLanguageKey: EnvironmentKey {
    static let defaultValue: DemoLanguage = .english
}
extension EnvironmentValues {
    var demoLanguage: DemoLanguage {
        get { self[DemoLanguageKey.self] }
        set { self[DemoLanguageKey.self] = newValue }
    }
}

struct DemoSessionRoot: View {
    @Environment(FarmStore.self) private var store
    var body: some View {
        let preferences = store.herd.demoPreferences
        Group {
            if preferences.isSessionActive || store.loadWarning != nil {
                RootView()
            } else {
                DemoEntryView(preferences: preferences)
            }
        }
        .environment(\.demoLanguage, preferences.language)
        .environment(\.locale, preferences.language.locale)
    }
}

struct DemoEntryView: View {
    @Environment(FarmStore.self) private var store
    let preferences: DemoPreferences
    @State private var language: DemoLanguage
    @State private var step: Int
    @State private var name: String
    @State private var role: String
    @State private var error: String?

    init(preferences: DemoPreferences) {
        self.preferences = preferences
        _language = State(initialValue: preferences.language)
        _step = State(initialValue: preferences.hasCompletedOnboarding ? 3 : 0)
        _name = State(initialValue: preferences.profile?.displayName ?? "")
        _role = State(initialValue: preferences.profile?.farmRole ?? "")
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    HStack {
                        Spacer()
                        Picker(language.text("Language", "Lugha"), selection: $language) {
                            ForEach(DemoLanguage.allCases) { item in Text(item.title).tag(item) }
                        }.pickerStyle(.segmented).frame(maxWidth: 220)
                    }
                    if step < 3 {
                        intro(artwork: step == 0 ? "ReferenceFarmOperations" : step == 1 ? "ReferenceFarmRecords" : "ReferenceFarmFinance",
                              icon: step == 0 ? "house.and.flag" : step == 1 ? "list.bullet.rectangle" : "chart.bar",
                              title: step == 0 ? language.text("Farm Operations", "Shughuli za shamba") : step == 1 ? language.text("Farm Records", "Rekodi za shamba") : language.text("Farm Finance", "Fedha za shamba"),
                              message: step == 0 ? language.text("Record your daily farm activities with your phone, including health and livestock records.", "Rekodi shughuli za kila siku za shamba kwa simu yako.") : step == 1 ? language.text("Keep animal, growth and reproduction records in one place.", "Hifadhi rekodi za wanyama, ukuaji na uzazi mahali pamoja.") : language.text("Track purchases, expenses and recorded sales.", "Fuatilia manunuzi, gharama na mauzo yaliyorekodiwa."))
                            .padding(.top, 60)
                        HStack(spacing: 8) {
                            ForEach(0..<3) { index in
                                Capsule().fill(step == index ? Palette.farmAccent : Color.secondary.opacity(0.25))
                                    .frame(width: step == index ? 22 : 8, height: 8)
                            }
                        }.accessibilityLabel("Page \(step + 1) of 3")
                    } else {
                        intro(artwork: "ReferenceFarmRecords", icon: "person.crop.circle",
                              title: language.text("Enter demo workspace", "Ingia kwenye eneo la majaribio"),
                              message: language.text("Create a local display profile. No password or online account is required.", "Unda wasifu wa ndani. Hakuna nenosiri wala akaunti ya mtandaoni inayohitajika."))
                        ReferenceCard {
                            VStack(alignment: .leading, spacing: 14) {
                                TextField(language.text("Display name", "Jina la kuonyesha"), text: $name).textContentType(.nickname)
                                Divider()
                                TextField(language.text("Farm role (optional)", "Jukumu shambani (si lazima)"), text: $role)
                            }.font(.body)
                        }
                        if let error { Text(error).foregroundStyle(.red) }
                        Text(language.text("Local simulation only. Signing in or out does not secure, isolate or delete farm records. Use fictional profile information.", "Ni majaribio ya ndani tu. Tumia taarifa za mfano."))
                            .font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center)
                    }
                }.padding(24).frame(maxWidth: .infinity)
            }
            .background(Palette.background)
            .safeAreaInset(edge: .bottom) {
                VStack(spacing: 12) {
                    if step < 3 {
                        Button { step += 1 } label: { ReferenceCTA(title: language.text("Next", "Endelea")) }.buttonStyle(.plain)
                        Button(language.text("Skip introduction", "Ruka utangulizi")) { step = 3 }
                    } else {
                        Button { enter(name: name, role: role) } label: { ReferenceCTA(title: language.text("Enter demo", "Ingia kwenye majaribio")) }.buttonStyle(.plain)
                        Button(language.text("Use sample profile", "Tumia wasifu wa mfano")) {
                            enter(name: language.text("Demo Farmer", "Mkulima wa Mfano"), role: "")
                        }
                    }
                }.padding(.horizontal, 24).padding(.vertical, 12).background(Palette.background)
            }
            .toolbar(.hidden, for: .navigationBar)
        }.environment(\.locale, language.locale)
    }

    private func intro(artwork: String, icon: String, title: String, message: String) -> some View {
        VStack(spacing: 24) {
            ReferenceArtwork(name: artwork, fallback: icon)
                .frame(maxWidth: 250).frame(height: 180).accessibilityHidden(true)
            Text(title).font(.title2.bold()).foregroundStyle(Palette.green)
                .multilineTextAlignment(.center).accessibilityAddTraits(.isHeader)
            Text(message).font(.body).foregroundStyle(.secondary).multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func enter(name: String, role: String) {
        do {
            try store.enterDemo(profile: DemoProfile(displayName: name, farmRole: role), language: language)
        } catch FarmError.invalidDemoProfile {
            error = language.text("Enter a display name.", "Weka jina la kuonyesha.")
        } catch { self.error = error.localizedDescription }
    }
}

struct DemoSettingsView: View {
    @Environment(FarmStore.self) private var store
    @Environment(\.demoLanguage) private var language
    @State private var edit = false
    @State private var confirmLeave = false
    @State private var error: String?
    var body: some View {
        List {
            Section(language.text("Profile", "Wasifu")) {
                if let profile = store.herd.demoPreferences.profile {
                    LabeledContent(language.text("Name", "Jina"), value: profile.displayName)
                    if let role = profile.farmRole {
                        LabeledContent(language.text("Farm role", "Jukumu shambani"), value: role)
                    }
                    Button(language.text("Edit profile", "Hariri wasifu")) { edit = true }
                } else {
                    Text(language.text("No local profile", "Hakuna wasifu wa ndani")).foregroundStyle(.secondary)
                }
            }
            Section(language.text("Preferences", "Mapendeleo")) {
                Picker(language.text("Language", "Lugha"), selection: Binding(
                    get: { store.herd.demoPreferences.language },
                    set: { value in
                        do { try store.setDemoLanguage(value); error = nil }
                        catch { self.error = error.localizedDescription }
                    }
                )) {
                    ForEach(DemoLanguage.allCases) { item in Text(item.title).tag(item) }
                }
                Text(language.text("Language applies to onboarding, profile, settings, main tabs and selected dashboard labels. Common form labels are translated; specialized details and errors remain in English.", "Lugha inatumika kwenye utangulizi, wasifu, mipangilio, vichupo vikuu na baadhi ya maandishi ya dashibodi. Maandishi ya kawaida ya fomu yametafsiriwa; maelezo maalumu na ujumbe wa makosa hubaki kwa Kiingereza."))
                    .font(.caption).foregroundStyle(.secondary)
            }
            Section(language.text("About this demo", "Kuhusu majaribio haya")) {
                LabeledContent(language.text("Version", "Toleo"), value: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.1.0")
                Text(language.text("Records are shared within this installation. Local profiles are not security boundaries. No credentials or backend services are used.", "Rekodi zinashirikiwa ndani ya usakinishaji huu. Wasifu wa ndani hautoi ulinzi wa ufikiaji. Hakuna taarifa za kuingia wala huduma za seva."))
                    .font(.caption).foregroundStyle(.secondary)
            }
            Section {
                Button(language.text("Leave demo", "Toka kwenye majaribio"), role: .destructive) { confirmLeave = true }
                    .disabled(store.loadWarning != nil)
            }
            if let error { Text(error).foregroundStyle(.red) }
        }.navigationTitle(language.text("Profile and settings", "Wasifu na mipangilio")).navigationBarTitleDisplayMode(.inline).toolbar(.visible, for: .navigationBar)
            .sheet(isPresented: $edit) {
                if let profile = store.herd.demoPreferences.profile {
                    NavigationStack { DemoProfileForm(profile: profile) }
                }
            }
            .confirmationDialog(language.text("Leave this local session?", "Toka kwenye kipindi hiki cha ndani?"), isPresented: $confirmLeave, titleVisibility: .visible) {
                Button(language.text("Leave demo", "Toka kwenye majaribio"), role: .destructive) {
                    do { try store.leaveDemo() } catch { self.error = error.localizedDescription }
                }
                Button(language.text("Cancel", "Ghairi"), role: .cancel) {}
            } message: {
                Text(language.text("Your profile and farm records remain on this device.", "Wasifu na rekodi za shamba zinabaki kwenye kifaa hiki."))
            }
    }
}

struct DemoProfileForm: View {
    @Environment(FarmStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.demoLanguage) private var language
    @State private var name: String
    @State private var role: String
    @State private var error: String?
    init(profile: DemoProfile) {
        _name = State(initialValue: profile.displayName)
        _role = State(initialValue: profile.farmRole ?? "")
    }
    var body: some View {
        Form {
            Section(language.text("Profile", "Wasifu")) {
                TextField(language.text("Display name", "Jina la kuonyesha"), text: $name)
                TextField(language.text("Farm role (optional)", "Jukumu shambani (si lazima)"), text: $role)
            }
            if let error { Text(error).foregroundStyle(.red) }
        }.navigationTitle(language.text("Edit profile", "Hariri wasifu")).navigationBarTitleDisplayMode(.inline).toolbar(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(language.text("Cancel", "Ghairi")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(language.text("Save", "Hifadhi")) {
                        do { try store.updateDemoProfile(DemoProfile(displayName: name, farmRole: role)); dismiss() }
                        catch FarmError.invalidDemoProfile { error = language.text("Enter a display name.", "Weka jina la kuonyesha.") }
                        catch { self.error = error.localizedDescription }
                    }
                }
            }
    }
}


