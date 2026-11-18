import Engine
import EngineDiagnostics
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

@Test func statusBarHiddenIsRejectedOnIOSBecauseItReachesTheHost() {
    let found = diagnostics("Text(\"Hi\").statusBarHidden()", platform: .iOS)
    #expect(found.first?.code == .unsupportedMember)
    #expect(found.first?.item.contains("outside the program's bounds") == true)
}

@Test func theIOSOnlyAPIsPrototypesUseCompileForIOS() {
    let programs = [
        "List { Text(\"a\") }.listStyle(.insetGrouped)",
        "List { Text(\"a\") }.listStyle(.grouped)",
        "Picker(\"P\", selection: $choice) { Text(\"A\").tag(0) }.pickerStyle(.wheel)",
        "NavigationStack { Form { Picker(\"P\", selection: $choice) { Text(\"A\").tag(0) }.pickerStyle(.navigationLink) } }",
        "TextField(\"N\", text: .constant(\"\")).keyboardType(.decimalPad).textContentType(.givenName).textInputAutocapitalization(.never)",
        "NavigationStack { List { Text(\"a\") }.toolbar { EditButton() } }",
        "List { Text(\"a\") }.listRowSpacing(4).listSectionSpacing(.compact)",
        "List { Text(\"a\") }.refreshable { flag.toggle() }",
        "Text(\"a\").background(Color(.systemGroupedBackground)).foregroundStyle(Color(uiColor: .secondaryLabel))",
        "ContentUnavailableView { Label(\"None\", systemImage: \"tray\") } description: { Text(\"Add one\") }",
        "List { Section(header: Text(\"H\"), footer: Text(\"F\")) { Text(\"a\") } }",
    ]
    for program in programs {
        #expect(diagnostics(program, platform: .iOS).isEmpty, "\(program): \(diagnostics(program, platform: .iOS))")
        #expect(diagnostics(program, platform: .macOS).first.map { [.unavailableOnPlatform, .unsupportedMember, .unsupportedSyntax].contains($0.code) } != false, "\(program) on macOS")
    }
}

@Test func theIOSAPIsLeftOutHaveDiagnostics() {
    let rejected: [(String, DiagnosticCode, String)] = [
        ("TextField(\"N\", text: .constant(\"\")).textContentType(.password)", .unsupportedMember, "marks a secret"),
        ("TextField(\"N\", text: .constant(\"\")).textContentType(.oneTimeCode)", .unsupportedMember, "marks a secret"),
        ("List { Text(\"a\") }.environment(\\.editMode, .constant(.active))", .unsupportedMember, "editMode"),
        ("Text(\"a\").foregroundStyle(Color(uiColor: .systemPurpleish))", .unsupportedMember, "UIKit color"),
        ("NavigationStack { Text(\"a\").navigationDestination(isPresented: $flag) { Text(\"b\") } }", .unsupportedMember, "navigationDestination(isPresented:)"),
        ("Button(\"a\") { flag.toggle() }.sensoryFeedback(.success, trigger: flag)", .unsupportedMember, "sensoryFeedback"),
        ("Text(\"a\").lineLimit(2...60)", .unsupportedMember, "line limit"),
        ("NavigationStack { Text(\"a\").toolbar { ToolbarItem(placement: .navigationBarLeading) { Text(\"b\") } } }", .unsupportedMember, "navigationBarLeading"),
        ("NavigationStack { Text(\"a\").navigationBarItems(trailing: Text(\"b\")) }", .unsupportedMember, "deprecated"),
    ]
    for (program, code, text) in rejected {
        let found = diagnostics(program, platform: .iOS)
        #expect(found.first?.code == code, "\(program): \(found)")
        #expect(found.first.map { $0.item.contains(text) } == true, "\(program): \(found)")
    }
    let refreshable = diagnostics("List { Text(\"a\") }.refreshable { flag.toggle() }", platform: .macOS)
    #expect(refreshable.first?.code == .unsupportedMember)
}

@Test func theHandWrittenMacOSRejectionsAreUnavailableOnMacOS() {
    let programs = [
        "List { Text(\"a\") }.listStyle(.insetGrouped)",
        "TabView { Text(\"a\") }.tabViewStyle(.page)",
        "Text(\"a\").navigationBarTitleDisplayMode(.inline)",
        "List { EditButton() }",
    ]
    for program in programs {
        let onMacOS = diagnostics(program, platform: .macOS)
        #expect(onMacOS.first?.code == .unavailableOnPlatform, "\(program) on macOS: \(onMacOS)")
        #expect(onMacOS.first?.item.contains("unavailable on macOS") == true, "\(program) on macOS: \(onMacOS)")
    }
}

@Test func nativeNavigationModifiersCompileForIOS() {
    #expect(compiles("NavigationStack { TabView { Text(\"a\") }.tabViewStyle(.page) }", platform: .iOS))
    #expect(compiles("NavigationStack { Text(\"a\").navigationBarTitleDisplayMode(.inline).navigationBarBackButtonHidden() }", platform: .iOS))
    #expect(compiles("Text(\"a\").sheet(isPresented: $flag) { Text(\"b\").presentationDragIndicator(.visible).interactiveDismissDisabled() }", platform: .iOS))
    #expect(compiles("Text(\"a\").fullScreenCover(isPresented: $flag) { Text(\"b\") }", platform: .iOS))
    #expect(compiles("NavigationStack { Text(\"a\").toolbar { ToolbarItem(placement: .topBarTrailing) { Button(\"Add\") { } }; ToolbarItem(placement: .bottomBar) { Text(\"b\") } } }", platform: .iOS))
    let fullScreen = diagnostics("Text(\"a\").fullScreenCover(isPresented: $flag) { Text(\"b\") }", platform: .macOS)
    #expect(fullScreen.first?.code == .unavailableOnPlatform)
    let placement = diagnostics("NavigationStack { Text(\"a\").toolbar { ToolbarItem(placement: .topBarTrailing) { Text(\"b\") } } }", platform: .macOS)
    #expect(placement.first?.code == .unavailableOnPlatform)
    let deprecated = diagnostics("NavigationStack { Text(\"a\").toolbar { ToolbarItem(placement: .navigationBarTrailing) { Text(\"b\") } } }", platform: .iOS)
    #expect(deprecated.first?.alternative == "use .topBarTrailing, which replaced it")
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

@Test(arguments: [
    ("ContentUnavailableView(\"No Mail\", systemImage: \"tray\", description: Image(systemName: \"tray\"))", DiagnosticCode.typeMismatch),
    ("ContentUnavailableView(\"No Mail\", systemImage: \"tray\", description: nil)", DiagnosticCode.unsupportedSyntax),
    ("ContentUnavailableView(\"No Mail\", systemImage: \"tray\", description: Text(\"a\"), extra: 1)", DiagnosticCode.wrongArguments),
    ("ContentUnavailableView(\"No Mail\")", DiagnosticCode.wrongArguments),
    ("ContentUnavailableView.search(text: 3)", DiagnosticCode.typeMismatch),
    ("ContentUnavailableView.search(query: \"a\")", DiagnosticCode.wrongArguments),
])
func unsupportedContentUnavailableFormsAreRejectedOnIOS(_ body: String, _ code: DiagnosticCode) {
    let found = diagnostics(body, platform: .iOS)
    #expect(found.contains { $0.code == code }, "\(found)")
}

@Test func contentUnavailableTitleFormsAndSearchCompileOnIOS() {
    #expect(compiles("ContentUnavailableView(\"No Mail\", systemImage: \"tray\", description: Text(\"New\").bold())", platform: .iOS))
    #expect(compiles("ContentUnavailableView(\"No Mail\", image: \"tray\")", platform: .iOS))
    #expect(compiles("VStack { ContentUnavailableView.search; ContentUnavailableView.search(text: \"q\") }", platform: .iOS))
}

@Test func appStorageCompilesOnBothPlatforms() {
    let source = """
    import SwiftUI

    struct ContentView: View {
        @AppStorage("currencyCode") private var currencyCode = "USD"
        var body: some View { Text(currencyCode) }
    }
    """
    for platform in [TargetPlatform.macOS, .iOS] {
        if case .rejected(let found) = compileProgram(source: source, platform: platform) {
            Issue.record("\(platform): \(found)")
        }
    }
}

@Test func detentsAndRowBackgroundsCompileOnIOS() {
    #expect(compiles("Text(\"a\").sheet(isPresented: $flag) { Text(\"b\").presentationDetents([.medium, .large]) }", platform: .iOS))
    #expect(compiles("List { Text(\"a\").listRowBackground(Color.yellow) }", platform: .iOS))
    #expect(compiles("List { Text(\"a\").listRowBackground(Color.yellow) }", platform: .macOS))
    #expect(!compiles("Text(\"a\").sheet(isPresented: $flag) { Text(\"b\").presentationDetents([.fraction(0.3)]) }", platform: .iOS))
}

@Test func categoryBarsAlongYCompileOnBothPlatforms() {
    let source = """
    import SwiftUI
    import Charts

    struct ContentView: View {
        let names = ["Home", "Food"]
        var body: some View {
            Chart(names, id: \\.self) { name in
                BarMark(x: .value("Total", 3.0), y: .value("Category", name))
            }
        }
    }
    """
    for platform in [TargetPlatform.iOS, .macOS] {
        if case .rejected(let found) = compileProgram(source: source, platform: platform) {
            Issue.record("\(platform): \(found)")
        }
    }
}

@Test(arguments: [
    "Text(\"a\").sheet(isPresented: $flag) { Text(\"b\").interactiveDismissDisabled() }",
    "Text(\"a\").sheet(isPresented: $flag) { Text(\"b\").presentationDragIndicator(.visible) }",
    "TabView { Text(\"a\") }.tabViewStyle(.automatic)",
    "TextField(\"Name\", text: .constant(\"\")).textContentType(.name)",
])
func apisMacOSHasButTheEngineLeavesOutAreNotCalledUnavailable(_ body: String) {
    let found = diagnostics(body, platform: .macOS)
    #expect(found.first?.code == .unsupportedMember, "\(found)")
    #expect(found.first?.item.contains("leaves out on macOS") == true, "\(found)")
    #expect(found.allSatisfy { !$0.item.contains("unavailable on macOS") }, "\(found)")
}

@Test func usernameContentTypeIsRejectedAsASecret() {
    let found = diagnostics("TextField(\"Name\", text: .constant(\"\")).textContentType(.username)", platform: .iOS)
    #expect(found.first?.code == .unsupportedMember, "\(found)")
    #expect(found.first?.item.contains("marks a secret") == true, "\(found)")
    #expect(compiles("TextField(\"Mail\", text: .constant(\"\")).textContentType(.emailAddress)", platform: .iOS))
}

@Test func navigationBarHiddenSuggestsLeavingItOut() {
    let found = diagnostics("NavigationStack { Text(\"a\").navigationBarHidden(true) }", platform: .iOS)
    #expect(found.first?.alternative?.contains("toolbar") == false, "\(found)")
}

@Test func toolbarBackgroundForTheNavigationBarCompilesOnIOSOnly() {
    let body = "NavigationStack { Text(\"a\").toolbarBackground(.hidden, for: .navigationBar) }"
    #expect(compiles(body, platform: .iOS))
    #expect(!compiles(body, platform: .macOS))
    let tabBar = diagnostics("NavigationStack { Text(\"a\").toolbarBackground(.hidden, for: .tabBar) }", platform: .iOS)
    #expect(tabBar.first?.code == .unsupportedMember, "\(tabBar)")
    let styled = diagnostics("NavigationStack { Text(\"a\").toolbarBackground(Color.red, for: .navigationBar) }", platform: .iOS)
    #expect(styled.first?.code == .unsupportedSyntax, "\(styled)")
}

@Test func textSelectionAndAccessibilityModifiersCompileOnBothPlatforms() {
    for platform in [TargetPlatform.macOS, .iOS] {
        #expect(compiles("Text(\"a\").textSelection(.enabled)", platform: platform), "\(platform)")
        #expect(compiles("Text(\"a\").accessibilityLabel(\"A\").accessibilityHint(\"B\").accessibilityValue(\"C\").accessibilityHidden(false).accessibilityAddTraits(.isHeader)", platform: platform), "\(platform)")
    }
}

@Test(arguments: [
    "Text(\"a\").sheet(isPresented: $flag) { Text(\"b\").presentationDetents([.height(200)]) }",
    "Text(\"a\").sheet(isPresented: $flag) { Text(\"b\").presentationDetents([.fraction(0.3)]) }",
    "Text(\"a\").sheet(isPresented: $flag) { Text(\"b\").presentationDetents([.medium], selection: .constant(.medium)) }",
])
func unsupportedDetentFormsAreRejectedOnIOS(_ body: String) {
    let found = diagnostics(body, platform: .iOS)
    #expect(found.first?.code == .unsupportedMember, "\(found)")
}

@Test func aMarkdownLinkInAStringLiteralIsRejectedOnIOSOnly() {
    for body in ["Text(\"Read [the docs](https://example.com)\")", "Text(\"Mail <mailto:a@example.com>\")", "Label(\"See [docs](https://example.com) \\(3)\", systemImage: \"book\")", "Text(\"Read \\u{5B}docs](https://example.com)\")", "Text(\"[a\\\\]b](https://example.com)\")", "Text(\"[a [b] c](https://example.com) \\(3)\")", "Text(\"\\u{3C}mailto:a@example.com>\")", "Text(\"Mail <help@example.com>\")", "Text(\"Mail \\u{3C}help@example.com>\")", "Text(\"Write to help@example.com\")", "Text(\"See https://example.com\")", "Text(\"See www.example.com\")"] {
        let found = diagnostics(body, platform: .iOS)
        #expect(found.first?.code == .unsupportedSyntax, "\(body)")
        #expect(found.first?.item.contains("Markdown link") == true, "\(body)")
        #expect(found.first?.line == 7, "\(body)")
        #expect(compiles(body, platform: .macOS), "\(body)")
    }
    #expect(compiles("Text(\"Plain [brackets] and (parentheses) and a < b > c\")", platform: .iOS))
    #expect(compiles("Text(verbatim: \"Write to help@example.com\")", platform: .iOS))
    #expect(!compiles("Text(\"[docs][1]\\n\\n[1]: https://example.com\")", platform: .iOS))
    #expect(compiles("Text(\"[docs][1]\\n\\n[1]: tel:5551234\")", platform: .iOS))
}

@Test func contentUnavailableViewTakesItsClosureFormOnMacOSOnlyWhenItHoldsNoOther() {
    let titleForm = "VStack { ContentUnavailableView(\"No Mail\", systemImage: \"tray\", description: Text(\"New messages appear here.\")); ContentUnavailableView.search(text: \"plums\") }"
    #expect(compiles(titleForm, platform: .macOS))
    #expect(compiles(titleForm, platform: .iOS))
    let closureForm = "ContentUnavailableView { Label(\"No Trips\", systemImage: \"airplane\") }"
    #expect(compiles(closureForm, platform: .iOS))
    #expect(compiles(closureForm, platform: .macOS))
    let nested = "ContentUnavailableView { Text(\"Outer\") } actions: { ContentUnavailableView { Text(\"Inner\") } }"
    #expect(compiles(nested, platform: .iOS))
    #expect(diagnostics(nested, platform: .macOS).first?.code == .unsupportedSyntax)
}

private func checkingTime(_ literal: String, platform: TargetPlatform) -> Duration {
    let clock = ContinuousClock()
    return clock.measure { _ = diagnostics("Text(\"\(literal)\")", platform: platform) }
}

@Test(arguments: [
    String(repeating: "[", count: 200_000),
    String(repeating: "<a:", count: 70_000),
    String(repeating: "[a](", count: 50_000),
])
func hostileLinkLiteralsCheckAsFastOnIOSAsOnMacOS(_ literal: String) {
    let macOS = checkingTime(literal, platform: .macOS)
    let iOS = checkingTime(literal, platform: .iOS)
    #expect(iOS < macOS + .milliseconds(100), "iOS \(iOS), macOS \(macOS)")
}

@Test(arguments: [1_000_000, 16 * 1024])
func nestedMarkdownChecksQuicklyOnIOS(length: Int) {
    let unit = "[*_`[**__``"
    let literal = String(repeating: unit, count: length / unit.count)
    let macOS = checkingTime(literal, platform: .macOS)
    let iOS = checkingTime(literal, platform: .iOS)
    #expect(iOS < macOS + .milliseconds(250), "iOS \(iOS), macOS \(macOS)")
}

@Test func aLiteralTooLongToCheckForLinksIsRejectedOnIOSOnly() {
    let body = "Text(\"" + String(repeating: "a.", count: 9_000) + "\")"
    #expect(diagnostics(body, platform: .iOS).first?.item.contains("too long to check") == true)
    #expect(compiles(body, platform: .macOS))
    #expect(compiles("Text(\"" + String(repeating: "ab", count: 9_000) + "\")", platform: .iOS))
}
