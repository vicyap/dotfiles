import AppKit
import SwiftUI

@main
struct KeepAwakeApp: App {
    @NSApplicationDelegateAdaptor private var appDelegate: AppDelegate

    var body: some Scene {
        Settings { EmptyView() }
    }
}

/// The app has no interface. macOS launches it in the background to perform
/// the switch's action, so it quits shortly after launch rather than staying
/// resident.
final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        Task {
            try? await Task.sleep(for: .seconds(10))
            NSApp.terminate(nil)
        }
    }
}
