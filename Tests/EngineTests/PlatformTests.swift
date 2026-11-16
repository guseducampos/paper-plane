import Engine
import Testing

private func diagnostics(_ body: String, platform: TargetPlatform) -> [Diagnostic] {
    let source = """
    import SwiftUI

    struct ContentView: View {
        @State private var flag = false
        @State private var choice = 0
        var body: some View {
            \(body)
        }
    }
    """
    guard case .rejected(let found) = compileProgram(source: source, platform: platform) else { return [] }
    return found
}

private func compiles(_ body: String, platform: TargetPlatform) -> Bool {
    let source = """
    import SwiftUI

    struct ContentView: View {
        @State private var flag = false
        var body: some View {
            \(body)
        }
    }
    """
    if case .compiled = compileProgram(source: source, platform: platform) { return true }
    return false
}

@Test func aProgramValidatesForEitherPlatform() {
    let body = "VStack { Toggle(\"On\", isOn: $flag); Text(\"Hi\").font(.title) }"
    #expect(compiles(body, platform: .macOS))
    #expect(compiles(body, platform: .iOS))
}

@Test func aModifierOnlyMacOSHasIsUnavailableOnIOS() {
    let found = diagnostics("Text(\"Hi\").pointerStyle(.link)", platform: .iOS)
    #expect(found.first?.code == .unavailableOnPlatform)
    #expect(found.first?.item.contains("unavailable on iOS") == true)
    let modifier = diagnostics("Text(\"Hi\").focusSection()", platform: .iOS)
    #expect(modifier.first?.item == "View.focusSection, which is unavailable on iOS")
    #expect(modifier.first?.alternative == "leave it out")
    #expect(diagnostics("Text(\"Hi\").pointerStyle(.link)", platform: .macOS).isEmpty)
}

@Test func aStyleOnlyMacOSHasIsUnavailableOnIOSWithAnAlternative() {
    let found = diagnostics("Toggle(\"On\", isOn: $flag).toggleStyle(.checkbox)", platform: .iOS)
    #expect(found.first?.code == .unavailableOnPlatform)
    #expect(found.first?.item == ".checkbox, which is unavailable on iOS")
    #expect(found.first?.alternative == "leave the toggle style out, or use .switch or .button")
    #expect(compiles("Toggle(\"On\", isOn: $flag).toggleStyle(.checkbox)", platform: .macOS))
}

@Test func aModifierOnlyIOSHasIsUnavailableOnMacOS() {
    let found = diagnostics("Text(\"Hi\").statusBarHidden()", platform: .macOS)
    #expect(found.first?.code == .unavailableOnPlatform)
    #expect(found.first?.item.contains("unavailable on macOS") == true)
}

@Test func aModifierOnlyIOSHasIsNotYetSupportedOnIOS() {
    let found = diagnostics("Text(\"Hi\").statusBarHidden()", platform: .iOS)
    #expect(found.first?.code == .unsupportedMember)
    #expect(found.first?.item.contains("not yet supported on iOS") == true)
}

@Test func theHandWrittenMacOSRejectionsAreNotYetSupportedOnIOS() {
    let programs = [
        "List { Text(\"a\") }.listStyle(.insetGrouped)",
        "TabView { Text(\"a\") }.tabViewStyle(.page)",
        "Text(\"a\").navigationBarTitleDisplayMode(.inline)",
        "List { EditButton() }",
    ]
    for program in programs {
        let onMacOS = diagnostics(program, platform: .macOS)
        let macOSText = onMacOS.first.map { $0.item + " " + ($0.alternative ?? "") } ?? ""
        #expect(macOSText.contains("unavailable on macOS"), "\(program) on macOS: \(onMacOS)")
        let onIOS = diagnostics(program, platform: .iOS)
        #expect(onIOS.first?.item.contains("not yet supported on iOS") == true, "\(program) on iOS: \(onIOS)")
    }
}

@Test func theRunningPlatformIsTheDefaultTarget() {
    #expect(TargetPlatform.current == .macOS)
    #expect(TargetPlatform(argument: "ios") == .iOS)
    #expect(TargetPlatform(argument: "macOS") == .macOS)
    #expect(TargetPlatform(argument: "tvos") == nil)
}

@Test func styleSuggestionsListOnlyTheTargetPlatformsValues() {
    let onMacOS = diagnostics("Picker(\"Pick\", selection: $choice) { Text(\"A\").tag(0) }.pickerStyle(.bogus)", platform: .macOS)
    let macOSChoices = onMacOS.first?.alternative ?? ""
    #expect(macOSChoices.contains(".radioGroup"))
    #expect(!macOSChoices.contains(".wheel"))
    #expect(!macOSChoices.contains(".navigationLink"))
    let onIOS = diagnostics("Picker(\"Pick\", selection: $choice) { Text(\"A\").tag(0) }.pickerStyle(.bogus)", platform: .iOS)
    let iOSChoices = onIOS.first?.alternative ?? ""
    #expect(iOSChoices.contains(".wheel"))
    #expect(!iOSChoices.contains(".radioGroup"))
}
