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

enum Palette {
    static let ink = Color(red: 0.12, green: 0.34, blue: 0.24)
    static let hero = Color(uiColor: headerUIColor)
    static let farmAccent = Color(red: 136.0 / 255, green: 182.0 / 255, blue: 66.0 / 255)
    static let green = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.72, green: 0.86, blue: 0.48, alpha: 1)
            : UIColor(red: 0.29, green: 0.48, blue: 0.12, alpha: 1)
    })
    static let lime = Color(red: 0.86, green: 0.93, blue: 0.72)
    static let yellow = Color(red: 249.0 / 255, green: 218.0 / 255, blue: 144.0 / 255)
    static let action = Color(red: 0.0, green: 0.67, blue: 0.34)
    static let background = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark ? .systemGroupedBackground : UIColor(white: 242.0 / 255, alpha: 1)
    })
    static let card = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark ? .secondarySystemGroupedBackground : .white
    })
    static let headerUIColor = UIColor { traits in
        traits.userInterfaceStyle == .dark || traits.accessibilityContrast == .high
            ? UIColor(red: 0.15, green: 0.34, blue: 0.22, alpha: 1)
            : UIColor(red: 136.0 / 255, green: 182.0 / 255, blue: 66.0 / 255, alpha: 1)
    }
}

@MainActor enum ReferenceAppearance {
    static func install() {
        let navigation = UINavigationBarAppearance()
        navigation.configureWithOpaqueBackground()
        navigation.backgroundColor = Palette.headerUIColor
        navigation.titleTextAttributes = [.foregroundColor: UIColor.white]
        navigation.largeTitleTextAttributes = [.foregroundColor: UIColor.white]
        navigation.shadowColor = .clear
        UINavigationBar.appearance().standardAppearance = navigation
        UINavigationBar.appearance().scrollEdgeAppearance = navigation
        UINavigationBar.appearance().compactAppearance = navigation
        UINavigationBar.appearance().tintColor = .white

        let tabs = UITabBarAppearance()
        tabs.configureWithOpaqueBackground()
        tabs.backgroundColor = .secondarySystemGroupedBackground
        tabs.shadowColor = UIColor.separator.withAlphaComponent(0.25)
        UITabBar.appearance().standardAppearance = tabs
        UITabBar.appearance().scrollEdgeAppearance = tabs
    }
}

enum ReferenceIcons {
    static func image(_ name: String, fallback: String) -> Image {
        if let image = UIImage(named: name) {
            return Image(uiImage: image.withRenderingMode(.alwaysTemplate))
        }
        return Image(systemName: fallback)
    }
}

struct ReferenceArtwork: View {
    let name: String
    let fallback: String
    var fill = false
    var body: some View {
        if let image = UIImage(named: name) {
            Image(uiImage: image).resizable().aspectRatio(contentMode: fill ? .fill : .fit)
        } else {
            Image(systemName: fallback).resizable().scaledToFit().padding(24)
                .foregroundStyle(Palette.green).background(Palette.lime.opacity(0.35))
        }
    }
}

struct ReferenceCTA: View {
    let title: String
    var icon: String = "chevron.right.2"
    var body: some View {
        HStack {
            Spacer(minLength: 0)
            Text(title).font(.headline).tracking(0.6)
            Spacer(minLength: 0)
            Image(systemName: icon).accessibilityHidden(true)
        }.foregroundStyle(Color(red: 0.28, green: 0.23, blue: 0.12))
            .padding(.horizontal, 20).padding(.vertical, 15)
            .frame(minHeight: 48)
            .background(Palette.yellow, in: Capsule())
    }
}

struct ReferenceCard<Content: View>: View {
    @ViewBuilder let content: Content
    var body: some View {
        content.padding(16).frame(maxWidth: .infinity, alignment: .leading)
            .background(Palette.card, in: RoundedRectangle(cornerRadius: 22))
    }
}

struct ReferenceTabStrip<T: Hashable>: View {
    let items: [(T, String)]
    @Binding var selection: T
    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 0) {
                ForEach(items.indices, id: \.self) { index in
                    let item = items[index]
                    Button { selection = item.0 } label: {
                        VStack(spacing: 9) {
                            Text(item.1.uppercased()).font(.subheadline).tracking(0.7)
                                .fixedSize(horizontal: true, vertical: false)
                            Rectangle().fill(selection == item.0 ? Palette.farmAccent : Color.clear).frame(height: 2)
                        }.padding(.horizontal, 14).padding(.top, 12)
                            .foregroundStyle(selection == item.0 ? Palette.green : Color.secondary)
                    }.buttonStyle(.plain)
                        .accessibilityAddTraits(selection == item.0 ? [.isSelected] : [])
                }
            }
        }.scrollIndicators(.hidden)
    }
}
enum FarmTab: Hashable { case home, records, reminders, profile }

struct RootView: View {
    @Environment(\.demoLanguage) private var language
    @Environment(FarmStore.self) private var store
    @State private var tab: FarmTab = .home
    @State private var showWarning = false

    var body: some View {
        TabView(selection: $tab) {
            NavigationStack { Dashboard(tab: $tab) }
                .tabItem { Label { Text(language.text("Home", "Mwanzo")) } icon: { ReferenceIcons.image("ReferenceHomeIcon", fallback: "house") } }.tag(FarmTab.home)
            NavigationStack { FarmActivityTimelineView() }
                .tabItem { Label { Text(language.text("Records", "Rekodi")) } icon: { ReferenceIcons.image("ReferenceRecordsIcon", fallback: "chart.bar.xaxis") } }.tag(FarmTab.records)
            NavigationStack { FarmRemindersView(farmID: nil) }
                .tabItem { Label { Text(language.text("Reminders", "Vikumbusho")) } icon: { ReferenceIcons.image("ReferenceBellIcon", fallback: "bell") } }.tag(FarmTab.reminders)
            NavigationStack { DemoSettingsView() }
                .tabItem { Label { Text(language.text("Profile", "Wasifu")) } icon: { ReferenceIcons.image("ReferenceProfileIcon", fallback: "person.crop.circle") } }.tag(FarmTab.profile)
        }
        .onAppear { showWarning = store.loadWarning != nil }
        .alert("Local storage", isPresented: $showWarning) {
            Button("OK") {}
        } message: { Text(store.loadWarning ?? "") }
    }
}

struct Dashboard: View {
    @Environment(\.demoLanguage) private var language
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(FarmStore.self) private var store
    @Binding var tab: FarmTab
    private enum Route: Hashable { case farms, animals, market }
    @State private var route: Route?
    @State private var add = false

    private var farmName: String {
        store.herd.farms.count == 1 ? (store.herd.farms.first?.name ?? "Your farms") : language.text("Your farms", "Mashamba yako")
    }
    private var columns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: 10, alignment: .top), count: typeSize.isAccessibilitySize ? 1 : 2)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(alignment: .center) {
                        Menu {
                            Button(language.text("Farms", "Mashamba")) { route = .farms }
                            Button(language.text("Animal records", "Rekodi za wanyama")) { route = .animals }
                            Button(language.text("Marketplace", "Soko")) { route = .market }
                            Button(language.text("Profile", "Wasifu")) { tab = .profile }
                        } label: {
                            Image(systemName: "line.3.horizontal").font(.title2.weight(.semibold))
                                .frame(minWidth: 44, minHeight: 44)
                        }.accessibilityLabel(language.text("Menu", "Menyu"))
                        Spacer()
                        NavigationLink { FarmListView() } label: {
                            Label(farmName, systemImage: "chevron.down")
                                .font(.subheadline.weight(.semibold)).lineLimit(2)
                                .padding(.horizontal, 14).padding(.vertical, 9)
                                .background(Palette.action, in: Capsule())
                        }.buttonStyle(.plain)
                    }
                    Text(language.text("Hello, ", "Habari, ") + (store.herd.demoPreferences.profile?.displayName ?? language.text("Farmer", "Mkulima")))
                        .font(.title2.bold())
                    Text(language.text("Here are some of the top activities to do today.", "Hizi ni baadhi ya shughuli muhimu za kufanya leo."))
                        .font(.body).fixedSize(horizontal: false, vertical: true)
                    Text(language.text("Independent local demo", "Mfano wa ndani")).font(.caption.weight(.semibold))
                        .foregroundStyle(Palette.yellow)
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 20).padding(.bottom, 24).padding(.top, 8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Palette.hero)

                VStack(spacing: 24) {
                    HStack(spacing: 10) {
                        Label(language.text("TODAY", "LEO"), systemImage: "calendar")
                            .font(.subheadline.bold()).foregroundStyle(.secondary)
                            .padding(.horizontal, 16).padding(.vertical, 13)
                            .background(Palette.card, in: Capsule())
                        Spacer(minLength: 0)
                        Text(Date.now.formatted(date: .abbreviated, time: .omitted))
                            .font(.subheadline.bold()).foregroundStyle(.white)
                            .fixedSize(horizontal: false, vertical: true)
                    }.padding(9).background(Palette.hero, in: Capsule())
                    Text(language.text("Farm Activities", "Shughuli za shamba"))
                        .font(.title3.bold()).foregroundStyle(.secondary)
                    LazyVGrid(columns: columns, spacing: 10) {
                        NavigationLink { RecordsView() } label: {
                            ActivityTile(title: language.text("My Animals", "Wanyama wangu"), icon: "tag.fill", referenceIcon: "ReferencePigIcon")
                        }
                        NavigationLink { ReproductionQuickEntry(kind: .heatDetection) } label: {
                            ActivityTile(title: language.text("Heat Detection", "Utambuzi wa joto"), icon: "thermometer.medium", referenceIcon: "ReferenceHeatIcon")
                        }
                        NavigationLink { ReproductionQuickEntry(kind: .insemination) } label: {
                            ActivityTile(title: language.text("Servicing", "Upandishaji"), icon: "heart")
                        }
                        NavigationLink { ReproductionQuickEntry(kind: .pregnancyCheck) } label: {
                            ActivityTile(title: language.text("Pregnancy Check", "Uchunguzi wa mimba"), icon: "stethoscope")
                        }
                        NavigationLink { HealthView() } label: {
                            ActivityTile(title: language.text("Animal Health", "Afya ya wanyama"), icon: "cross.case")
                        }
                        NavigationLink { MarketplaceView() } label: {
                            ActivityTile(title: language.text("Marketplace", "Soko"), icon: "cart")
                        }
                        Button { add = true } label: {
                            ActivityTile(title: language.text("Register Animal", "Sajili mnyama"), icon: "plus.circle")
                        }
                        NavigationLink { FarmListView() } label: {
                            ActivityTile(title: language.text("Farm Management", "Usimamizi wa mashamba"), icon: "house.and.flag")
                        }
                        NavigationLink { ReproductionOverview() } label: {
                            ActivityTile(title: language.text("Reproduction", "Uzazi"), icon: "heart.text.square")
                        }
                        Button { tab = .reminders } label: {
                            ActivityTile(title: language.text("Farm Reminders", "Vikumbusho"), icon: "bell")
                        }
                    }.buttonStyle(.plain)
                    ReferenceCard {
                        VStack(alignment: .leading, spacing: 12) {
                            Text(language.text("Herd overview", "Muhtasari wa kundi")).font(.headline)
                            LabeledContent(language.text("Active pigs", "Nguruwe hai"), value: store.herd.pigs.filter { $0.status == .active }.count.formatted())
                            LabeledContent(language.text("With vaccine record", "Wenye rekodi ya chanjo"), value: store.herd.pigs.filter { $0.status == .active && !$0.vaccinations.isEmpty }.count.formatted())
                        }
                    }
                    Button { tab = .records } label: {
                        ActionRow(title: language.text("Recent Farm Activities", "Shughuli za hivi karibuni"), subtitle: language.text("View recorded events", "Tazama rekodi"), icon: "clock")
                    }.buttonStyle(.plain)
                }.padding(20)
            }
        }.background(Palette.background)
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(item: $route) { destination in
                switch destination {
                case .farms: FarmListView()
                case .animals: RecordsView()
                case .market: MarketplaceView()
                }
            }
            .sheet(isPresented: $add) { NavigationStack { RegistrationView() } }
    }
}

struct ActivityTile: View {
    let title: String
    let icon: String
    var referenceIcon: String? = nil
    var body: some View {
        VStack(spacing: 10) {
            Text(title).font(.headline).multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            if let referenceIcon {
                ReferenceIcons.image(referenceIcon, fallback: icon)
                    .resizable().scaledToFit().frame(width: 28, height: 28).accessibilityHidden(true)
            } else {
                Image(systemName: icon).font(.title2).accessibilityHidden(true)
            }
        }.foregroundStyle(.white)
            .padding(14).frame(maxWidth: .infinity, minHeight: 150)
            .background(LinearGradient(colors: [Palette.action, Palette.ink], startPoint: .top, endPoint: .bottom), in: RoundedRectangle(cornerRadius: 20))
    }
}

struct ReproductionQuickEntry: View {
    @Environment(FarmStore.self) private var store
    let kind: ReproductionKind
    @State private var selected: Pig?
    var body: some View {
        List {
            let eligible = store.herd.records(status: .active).filter { $0.sex == .female }
            if eligible.isEmpty { ContentUnavailableView("No eligible animals", systemImage: "tag") }
            ForEach(eligible) { pig in
                Button { selected = pig } label: { LabeledContent(pig.tag, value: pig.breed) }
            }
        }.navigationTitle(kind.rawValue)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(.visible, for: .navigationBar)
            .sheet(item: $selected) { pig in NavigationStack { ReproductionForm(pig: pig, kind: kind) } }
    }
}
struct Metric: View {
    let title: String; let value: Int; let icon: String
    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            Image(systemName: icon).foregroundStyle(Palette.green).font(.title2).accessibilityHidden(true)
            Text("\(value)").font(.title.bold())
            Text(title).font(.caption).foregroundStyle(.secondary)
        }.fixedSize(horizontal: false, vertical: true).frame(maxWidth: .infinity, alignment: .leading).padding(16).background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18))
    }
}
struct ActionRow: View {
    let title: String; let subtitle: String; let icon: String
    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: icon).font(.title2).foregroundStyle(Palette.ink).frame(width: 42, height: 42).background(Palette.lime, in: RoundedRectangle(cornerRadius: 12))
            VStack(alignment: .leading, spacing: 4) { Text(title).font(.headline); Text(subtitle).font(.caption).foregroundStyle(.secondary) }.fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 8); Image(systemName: "chevron.right").font(.caption.weight(.semibold)).foregroundStyle(.secondary).accessibilityHidden(true)
        }.padding(14).background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16)).accessibilityElement(children: .combine)
    }
}
