import Foundation
import WidgetKit

/// `keep-awake on | off | status`. Prints `on` or `off`.
enum CommandLineTool {
    static func run(_ arguments: [String]) -> Int32 {
        do {
            switch arguments {
            case ["on"]:
                try SleepSetting.setDisabled(true)
                redrawSwitch()
            case ["off"]:
                try SleepSetting.setDisabled(false)
                redrawSwitch()
            case ["status"]:
                break
            default:
                printError("Usage: keep-awake on | off | status")
                return 2
            }
            print(try SleepSetting.isDisabled() ? "on" : "off")
            return 0
        } catch {
            printError("keep-awake: \(error.localizedDescription)")
            return 1
        }
    }

    /// Asks Control Center to redraw the switch. macOS may defer the redraw.
    /// The request is sent asynchronously, so wait for a reply on the same
    /// connection before the process exits.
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
