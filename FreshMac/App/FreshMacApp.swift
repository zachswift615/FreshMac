import SwiftUI
import AppKit

@main
struct FreshMacApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
    }
}

/// Ensures the app becomes a normal foreground app and its window comes to the
/// front, even when launched directly via `swift run` (which otherwise starts
/// as a background/accessory process with an unfocused window).
final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }
}

struct ContentView: View {
    @State private var selectedTab = 0
    @StateObject private var cleanupViewModel = CleanupViewModel()

    var body: some View {
        TabView(selection: $selectedTab) {
            DashboardView(selectedTab: $selectedTab)
                .environmentObject(cleanupViewModel)
                .tabItem {
                    Label("Dashboard", systemImage: "house.fill")
                }
                .tag(0)

            ApplicationsView()
                .tabItem {
                    Label("Applications", systemImage: "app.fill")
                }
                .tag(1)

            CleanupView(viewModel: cleanupViewModel)
                .tabItem {
                    Label("Cleanup", systemImage: "sparkles")
                }
                .tag(2)

            StorageView()
                .tabItem {
                    Label("Storage", systemImage: "internaldrive")
                }
                .tag(3)

            PerformanceView()
                .tabItem {
                    Label("Performance", systemImage: "speedometer")
                }
                .tag(4)
        }
        .frame(minWidth: 800, minHeight: 600)
    }
}
