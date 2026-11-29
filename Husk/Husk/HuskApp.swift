//
//  HuskApp.swift
//  Husk
//

import SwiftUI

@main
struct HuskApp: App {
    @AppStorage("husk.hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @FocusedValue(\.huskCleanModel) private var cleanModel
    @FocusedBinding(\.huskSection) private var section
    var body: some Scene {
        WindowGroup {
            ContentView()

        }
        .defaultSize(width: hasCompletedOnboarding ? 1120 : HuskTheme.onboardingWidth,
                     height: hasCompletedOnboarding ? 740 : HuskTheme.onboardingHeight)
        .windowResizability(.contentSize)
        .windowStyle(.hiddenTitleBar)
        .windowToolbarStyle(.unifiedCompact(showsTitle: false))
        .commands {
            CommandGroup(replacing: .newItem) {}
            CommandMenu("Husk") {
                Button("Scan Clean Targets") {
                    cleanModel?.startScan()
                }
                .keyboardShortcut("r", modifiers: [.command])
                .disabled(cleanModel == nil || cleanModel?.isBusy == true)
                Divider()
                Button("Cleanup") { section = .clean }
                    .keyboardShortcut("1", modifiers: [.command])
                    .disabled(section == nil)
                Button("AI Storage") { section = .aiStorage }
                    .keyboardShortcut("2", modifiers: [.command])
                    .disabled(section == nil)
                Button("Storage Map") { section = .analyze }
                    .keyboardShortcut("3", modifiers: [.command])
                    .disabled(section == nil)
                Button("Applications") { section = .apps }
                    .keyboardShortcut("4", modifiers: [.command])
                    .disabled(section == nil)
                Button("System Status") { section = .status }
                    .keyboardShortcut("5", modifiers: [.command])
                    .disabled(section == nil)
                Button("Maintenance") { section = .optimize }
                    .keyboardShortcut("6", modifiers: [.command])
                    .disabled(section == nil)
            }
        }

        Settings {
            SettingsPane()
        }
    }
}

private struct SettingsPane: View {
    @State private var permissions = PermissionService()
    @AppStorage("husk.appearance") private var appearance = "system"

    var body: some View {
        SettingsView()
            .environment(permissions)
            .frame(width: 600, height: 580)
            .preferredColorScheme(appearance == "dark" ? .dark : appearance == "light" ? .light : nil)
            .task { permissions.refresh() }
    }
}
