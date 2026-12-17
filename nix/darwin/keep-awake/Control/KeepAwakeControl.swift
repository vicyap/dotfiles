import AppIntents
import SwiftUI
import WidgetKit

@main
struct KeepAwakeControls: WidgetBundle {
    var body: some Widget {
        KeepAwakeToggle()
    }
}

struct KeepAwakeToggle: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "com.vicyap.KeepAwake.Toggle", provider: SleepSettingProvider()) { isOn in
            ControlWidgetToggle("Keep Awake", isOn: isOn, action: KeepAwakeIntent()) { isOn in
                Image(systemName: isOn ? "cup.and.heat.waves.fill" : "cup.and.heat.waves")
            }
        }
        .displayName("Keep Awake")
        .description("Keeps the Mac awake, even with the lid closed.")
    }
}

struct SleepSettingProvider: ControlValueProvider {
    var previewValue: Bool { false }

    func currentValue() async throws -> Bool {
        try SleepSetting.isDisabled()
    }
}
