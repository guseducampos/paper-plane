import Engine

public struct AgentInstructions: Sendable {
    public let text: String

    public init(manifest: HostManifest, guidance: String = "") {
        let sections = [guidance, skillGuide, contractGuide(for: manifest)]
        text = sections.filter { !$0.isEmpty }.joined(separator: "\n\n")
    }
}

func contractGuide(for manifest: HostManifest) -> String {
    let contract = ContractGuide(manifest)
    guard !contract.data.isEmpty || !contract.calls.isEmpty || !contract.events.isEmpty else {
        return "# What the app provides\n\nThis app provides no data and no actions. Do not import `Capabilities`."
    }
    var lines = [
        "# What the app provides",
        "",
        "Write `import Capabilities` to use what follows. Use only these names, and copy the types you need into the card. Every function here is async and can throw.",
    ]
    if !contract.types.isEmpty {
        lines += ["", "## Types", "", "```swift", contract.types.joined(separator: "\n\n"), "```"]
    }
    if !contract.data.isEmpty {
        lines += ["", "## Data", ""]
        lines += contract.data.map(\.dataLine)
    }
    if !contract.calls.isEmpty {
        lines += ["", "## Actions that return a value", ""]
        lines += contract.calls.map(\.callLine)
    }
    if !contract.events.isEmpty {
        lines += ["", "## Actions that return nothing", ""]
        lines += contract.events.map(\.eventLine)
    }
    return lines.joined(separator: "\n")
}

struct ContractUse {
    let expression: String
    let input: String?
    let result: String?
    let about: String

    var dataLine: String {
        line("`\(expression)` returns \(result.map { "the JSON of `\($0)`" } ?? "JSON of any shape").")
    }

    var callLine: String {
        line("`\(expression)`, where \(inputText), returns \(result.map { "the JSON of `\($0)`" } ?? "JSON of any shape").")
    }

    var eventLine: String {
        line("`\(expression)`, where \(inputText).")
    }

    private var inputText: String {
        input.map { "`input` is a `\($0)`" } ?? "`input` is JSON of any shape"
    }

    private func line(_ text: String) -> String {
        about.isEmpty ? "- \(text)" : "- \(text) \(about)"
    }
}

struct ContractGuide {
    let types: [String]
    let data: [ContractUse]
    let calls: [ContractUse]
    let events: [ContractUse]

    init(_ manifest: HostManifest) {
        var types = ContractTypes(types: manifest.types)
        var data: [ContractUse] = []
        var calls: [ContractUse] = []
        var events: [ContractUse] = []
        for (key, schema) in manifest.data.sorted(by: { $0.key < $1.key }) {
            data.append(ContractUse(
                expression: "try await HostData.read(\"\(escaped(key))\")",
                input: nil,
                result: types.typeName(for: schema, suggested: typeCase(key)),
                about: schema.description.map(sentence) ?? ""
            ))
        }
        for (name, action) in manifest.actions.sorted(by: { $0.key < $1.key }) {
            let input = types.typeName(for: action.input, suggested: "\(typeCase(name))Input")
            let about = [action.description.map(sentence), action.requiresApproval ? "The app asks the user to approve each call." : nil]
                .compactMap { $0 }.joined(separator: " ")
            guard let output = action.output else {
                let expression = "try await Host.emit(\"\(escaped(name))\", payload: String(decoding: JSONEncoder().encode(input), as: UTF8.self))"
                events.append(ContractUse(expression: expression, input: input, result: nil, about: about))
                continue
            }
            calls.append(ContractUse(
                expression: "try await Host.call(\"\(escaped(name))\", payload: JSONEncoder().encode(input))",
                input: input,
                result: types.typeName(for: output, suggested: "\(typeCase(name))Output"),
                about: about
            ))
        }
        self.types = types.declarations
        self.data = data
        self.calls = calls
        self.events = events
    }
}

private func sentence(_ text: String) -> String {
    let line = singleLine(text)
    return line.hasSuffix(".") || line.isEmpty ? line : "\(line)."
}
