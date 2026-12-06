import AppKit
import SwiftUI

@main
struct VernisApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        DocumentGroup(newDocument: VernisDocument()) { file in
            EditorView(document: file.$document,
                       fileName: file.fileURL?.deletingPathExtension().lastPathComponent ?? S.untitled)
        }
        .commands {
            CommandGroup(after: .appInfo) {
                if Updater.isConfigured {
                    Button(S.checkUpdates) { Updater.checkNow() }
                }
            }
        }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        Updater.startAutomaticChecks()
    }
}
