import AppKit
import SwiftUI

final class KORAAppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)

        DispatchQueue.main.async {
            if let window = NSApp.windows.first {
                window.titlebarAppearsTransparent = true
                window.titleVisibility = .hidden
                window.styleMask.insert(.fullSizeContentView)
                window.isMovableByWindowBackground = false
                window.backgroundColor = NSColor(red: 0.945, green: 0.929, blue: 0.902, alpha: 1.0)
                window.minSize = NSSize(width: 1060, height: 680)
            }
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        let sem = DispatchSemaphore(value: 0)
        Task.detached {
            await MediaEngineClient.shared.shutdown()
            sem.signal()
        }
        _ = sem.wait(timeout: .now() + 1.5)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }
}

@main
struct KORAApp: App {
    @NSApplicationDelegateAdaptor(KORAAppDelegate.self) private var appDelegate
    @State private var state = AppState()

    var body: some Scene {
        WindowGroup("Sable") {
            ZStack {
                MainWorkspaceView()
                    .environment(state)
                    .opacity(state.showLaunchSequence ? 0.0 : 1.0)
                    .scaleEffect(state.showLaunchSequence ? 0.99 : 1.0)

                if state.showLaunchSequence {
                    LaunchSequenceView()
                        .environment(state)
                        .transition(.opacity.combined(with: .scale(scale: 1.015)))
                        .zIndex(100)
                }
            }
            .frame(minWidth: 1060, minHeight: 680)
            .preferredColorScheme(.light)
            .task {
                await state.runBootSequence()
            }
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 1320, height: 840)
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("New Conversation") {
                    state.activeStudio = .chat
                    state.newConversation()
                }
                .keyboardShortcut("n", modifiers: .command)
            }

            CommandMenu("Sable") {
                Button("Quick Search") {
                    withAnimation(KORATheme.springSnappy) {
                        state.showCommandPalette.toggle()
                    }
                }
                .keyboardShortcut("k", modifiers: .command)

                Divider()

                ForEach(KORAStudio.allCases) { studio in
                    Button(studio.fullTitle) {
                        withAnimation(KORATheme.springFluid) {
                            state.activeStudio = studio
                        }
                    }
                    .keyboardShortcut(KeyEquivalent(Character(studio.shortcutKey)), modifiers: .command)
                }

                Divider()

                Button("Free Local Memory") {
                    Task { await state.flushAllUnifiedMemory() }
                }
                .keyboardShortcut("m", modifiers: [.command, .shift])
            }
        }
    }
}
