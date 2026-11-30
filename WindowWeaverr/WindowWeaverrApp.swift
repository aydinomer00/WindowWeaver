//
//  WindowWeaverrApp.swift
//  WindowWeaver
//
//  Created by Ömer Murat Aydın on 7.02.2025.
//

import SwiftUI

/// WindowWeaver lives in the menu bar. Its windows (welcome, settings) are managed by
/// AppKit controllers, so the only scene here is an empty Settings scene.
@main
struct WindowWeaverrApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        Settings {
            EmptyView()
        }
        .commands {
            CommandGroup(replacing: .appSettings) {
                Button("Settings…") {
                    SettingsWindowController.shared.show()
                }
                .keyboardShortcut(",")
            }
        }
    }
}
