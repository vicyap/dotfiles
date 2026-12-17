import AppIntents

/// Identifies the Control Center switch, for drawing it and asking it to redraw.
let keepAwakeControlKind = "com.vicyap.KeepAwake.Toggle"

/// The switch's action: turns SleepDisabled on or off.
struct KeepAwakeIntent: SetValueIntent {
    static let title: LocalizedStringResource = "Keep Awake"

    // Changing the setting runs sudo, which the sandboxed control extension
    // cannot, so the system launches the app to perform this.
    static var allowedExecutionTargets: IntentExecutionTargets { .main }

    @Parameter(title: "Keep Awake")
    var value: Bool

    func perform() async throws -> some IntentResult {
        try SleepSetting.setDisabled(value)
        return .result()
    }
}
