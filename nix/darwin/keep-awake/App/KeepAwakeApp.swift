import AppKit
import SwiftUI

/// The executable is both the app and the `keep-awake` command. The command on
/// PATH, from keep-awake.nix, runs this binary with argv[0] set to keep-awake.
@main
enum Main {
    static func main() {
        if URL(filePath: CommandLine.arguments[0]).lastPathComponent == "keep-awake" {
            exit(CommandLineTool.run(Array(CommandLine.arguments.dropFirst())))
        }
        KeepAwakeApp.main()
    }
}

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
