//
//  WindowWeaverrApp.swift
//  WindowWeaver
//
//  Created by Ömer Murat Aydın on 7.02.2025.
//

import SwiftUI

@main
struct WindowWeaverrApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .windowStyle(.hiddenTitleBar)
        .commands {
            CommandGroup(replacing: .newItem) {}
            CommandGroup(replacing: .appSettings) {
                Button("Settings…") {
                    SettingsWindowController.shared.show()
                }
                .keyboardShortcut(",")
            }
        }
    }
}
