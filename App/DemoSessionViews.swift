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
        _step = State(initialValue: preferences.hasCompletedOnboarding ? 2 : 0)
        _name = State(initialValue: preferences.profile?.displayName ?? "")
        _role = State(initialValue: preferences.profile?.farmRole ?? "")
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    Label("PigFarm", systemImage: "leaf.fill")
                        .font(.largeTitle.bold()).foregroundStyle(Palette.green)
                        .accessibilityAddTraits(.isHeader)
                    Picker(language.text("Language", "Lugha"), selection: $language) {
                        ForEach(DemoLanguage.allCases) { item in Text(item.title).tag(item) }
                    }.pickerStyle(.segmented)
                    if step == 0 {
                        intro(icon: "tag", title: language.text("Know your herd", "Fahamu kundi lako"), message: language.text("Register animals and follow health, weight and reproduction records.", "Sajili wanyama na fuatilia rekodi za afya, uzito na uzazi."))
                    } else if step == 1 {
                        intro(icon: "chart.bar", title: language.text("Manage your farm", "Simamia shamba lako"), message: language.text("Organize farm rooms, record costs and export local reports.", "Panga vyumba vya shamba, rekodi gharama na hamisha ripoti za ndani."))
                    } else {
                        intro(icon: "person.crop.circle", title: language.text("Enter demo workspace", "Ingia kwenye eneo la majaribio"), message: language.text("Create a local display profile. No password or online account is required.", "Unda wasifu wa ndani. Hakuna nenosiri wala akaunti ya mtandaoni inayohitajika."))
                        VStack(alignment: .leading, spacing: 12) {
                            TextField(language.text("Display name", "Jina la kuonyesha"), text: $name)
                                .textContentType(.nickname).textFieldStyle(.roundedBorder)
                            TextField(language.text("Farm role (optional)", "Jukumu shambani (si lazima)"), text: $role)
                                .textFieldStyle(.roundedBorder)
                        }
                    }
                    if let error { Text(error).foregroundStyle(.red) }
                    if step < 2 {
                        Button(language.text("Next", "Endelea")) { step += 1 }
                            .buttonStyle(.borderedProminent).frame(maxWidth: .infinity)
                        Button(language.text("Skip introduction", "Ruka utangulizi")) { step = 2 }
                            .frame(maxWidth: .infinity)
                    } else {
                        Button(language.text("Enter demo", "Ingia kwenye majaribio")) {
                            enter(name: name, role: role)
                        }.buttonStyle(.borderedProminent).frame(maxWidth: .infinity)
                        Button(language.text("Use sample profile", "Tumia wasifu wa mfano")) {
                            enter(name: language.text("Demo Farmer", "Mkulima wa Mfano"), role: "")
                        }.frame(maxWidth: .infinity)
                    }
                    Text(language.text("Local simulation only. Signing in or out does not secure, isolate or delete farm records. Use fictional profile information.", "Ni majaribio ya ndani tu. Kuingia au kutoka hakulindi, hakutengi wala kufuta rekodi za shamba. Tumia taarifa za mfano."))
                        .font(.caption).foregroundStyle(.secondary)
                }.padding(24)
            }
            .navigationTitle(language.text("Welcome", "Karibu"))
            .navigationBarTitleDisplayMode(.inline)
        }.environment(\.locale, language.locale)
    }

    private func intro(icon: String, title: String, message: String) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Image(systemName: icon).font(.system(size: 44)).foregroundStyle(Palette.green).accessibilityHidden(true)
            Text(title).font(.title.bold()).accessibilityAddTraits(.isHeader)
            Text(message).font(.body).foregroundStyle(.secondary)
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
                LabeledContent(language.text("Version", "Toleo"), value: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0.0")
                Text(language.text("Records are shared within this installation. Local profiles are not security boundaries. No credentials or backend services are used.", "Rekodi zinashirikiwa ndani ya usakinishaji huu. Wasifu wa ndani hautoi ulinzi wa ufikiaji. Hakuna taarifa za kuingia wala huduma za seva."))
                    .font(.caption).foregroundStyle(.secondary)
            }
            Section {
                Button(language.text("Leave demo", "Toka kwenye majaribio"), role: .destructive) { confirmLeave = true }
                    .disabled(store.loadWarning != nil)
            }
            if let error { Text(error).foregroundStyle(.red) }
        }.navigationTitle(language.text("Profile and settings", "Wasifu na mipangilio"))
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
        }.navigationTitle(language.text("Edit profile", "Hariri wasifu")).navigationBarTitleDisplayMode(.inline)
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


