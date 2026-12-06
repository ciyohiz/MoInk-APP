import SwiftUI

enum MoInkTheme {
    static let paper = Color(red: 0.965, green: 0.945, blue: 0.910)
    static let ink = Color(red: 0.16, green: 0.15, blue: 0.13)
    static let muted = Color(red: 0.48, green: 0.44, blue: 0.38)
    static let accent = Color(red: 0.88, green: 0.45, blue: 0.20)
    static let line = Color(red: 0.86, green: 0.82, blue: 0.75)
}

struct RootView: View {
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var store = AppStore()
    @StateObject private var location = LocationController()

    var body: some View {
        TabView {
            NavigationView {
                DeviceView()
                    .environmentObject(store)
            }
            .navigationViewStyle(StackNavigationViewStyle())
            .tabItem { Label("设备", systemImage: "square.grid.2x2") }

            NavigationView {
                CalendarView()
                    .environmentObject(store)
                    .environmentObject(location)
            }
            .navigationViewStyle(StackNavigationViewStyle())
            .tabItem { Label("日历", systemImage: "calendar") }

            NavigationView {
                EditorView()
                    .environmentObject(store)
            }
            .navigationViewStyle(StackNavigationViewStyle())
            .tabItem { Label("编辑", systemImage: "photo") }

            NavigationView {
                GalleryView()
                    .environmentObject(store)
            }
            .navigationViewStyle(StackNavigationViewStyle())
            .tabItem { Label("图库", systemImage: "photo.on.rectangle") }

            NavigationView {
                SettingsView()
                    .environmentObject(store)
            }
            .navigationViewStyle(StackNavigationViewStyle())
            .tabItem { Label("设置", systemImage: "gearshape") }
        }
        .accentColor(MoInkTheme.accent)
        .preferredColorScheme(.light)
        .onAppear { store.refresh() }
        .onChange(of: scenePhase) { phase in
            if phase == .active { store.refresh() }
        }
    }
}

@main
struct MoInkApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
        }
    }
}
