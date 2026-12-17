import AppIntents
import Foundation
import IOKit

/// The system-wide SleepDisabled power setting that `pmset -a disablesleep`
/// changes. While it is on, the Mac does not sleep, even with the lid closed.
/// It is separate from the sleep timers in System Settings.
enum SleepSetting {
    /// Reads the setting from the power management root domain, which the
    /// sandboxed control extension can query.
    static func isDisabled() throws -> Bool {
        let domain = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceNameMatching("IOPMrootDomain"))
        guard domain != IO_OBJECT_NULL else { throw SleepSettingError.unreadable }
        defer { IOObjectRelease(domain) }
        let value = IORegistryEntryCreateCFProperty(domain, "SleepDisabled" as CFString, kCFAllocatorDefault, 0)?
            .takeRetainedValue()
        guard let disabled = value as? Bool else { throw SleepSettingError.unreadable }
        return disabled
    }

    /// Changes the setting through the passwordless `sudo pmset` rule in lima.nix.
    static func setDisabled(_ disabled: Bool) throws {
        let pmset = Process()
        pmset.executableURL = URL(filePath: "/usr/bin/sudo")
        pmset.arguments = ["-n", "/usr/bin/pmset", "-a", "disablesleep", disabled ? "1" : "0"]
        try pmset.run()
        pmset.waitUntilExit()
        guard pmset.terminationStatus == 0 else { throw SleepSettingError.unchanged }
    }
}

enum SleepSettingError: LocalizedError, CustomLocalizedStringResourceConvertible {
    case unreadable
    case unchanged

    var localizedStringResource: LocalizedStringResource {
        switch self {
        case .unreadable:
            "Couldn't read the sleep setting."
        case .unchanged:
            "Couldn't change the sleep setting. sudo must allow /usr/bin/pmset without a password."
        }
    }

    var errorDescription: String? { String(localized: localizedStringResource) }
}
