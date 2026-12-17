import Foundation
import WidgetKit

/// `keep-awake enable | disable | status`. Prints `enabled` or `disabled`.
enum CommandLineTool {
    static func run(_ arguments: [String]) -> Int32 {
        do {
            switch arguments {
            case ["enable"]:
                try SleepSetting.setDisabled(true)
                redrawSwitch()
            case ["disable"]:
                try SleepSetting.setDisabled(false)
                redrawSwitch()
            case ["status"]:
                break
            default:
                printError("Usage: keep-awake enable | disable | status")
                return 2
            }
            print(try SleepSetting.isDisabled() ? "enabled" : "disabled")
            return 0
        } catch {
            printError("keep-awake: \(error.localizedDescription)")
            return 1
        }
    }

    /// Control Center redraws the switch only when asked. The request is sent
    /// asynchronously, so wait for a reply on the same connection before the
    /// process exits.
    private static func redrawSwitch() {
        ControlCenter.shared.reloadControls(ofKind: keepAwakeControlKind)
        let replied = DispatchSemaphore(value: 0)
        Task {
            _ = try? await ControlCenter.shared.currentControls()
            replied.signal()
        }
        replied.wait()
    }

    private static func printError(_ message: String) {
        FileHandle.standardError.write(Data((message + "\n").utf8))
    }
}
