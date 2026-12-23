import Engine
import Foundation

public struct CardReport: Sendable, Equatable {
    public var state: StateSnapshot
    public var failure: String?

    public init(state: StateSnapshot = StateSnapshot(), failure: String? = nil) {
        self.state = state
        self.failure = failure
    }
}

private let maximumContextBytes = 16 << 10

func cardContext(_ report: CardReport?, activity: [AgentActivity]) -> String? {
    var members: [String: JSONValue] = [:]
    members["failure"] = (report?.failure).map(JSONValue.string)
    if let state = report?.state, !state.views.isEmpty {
        let isTooLarge = state.isTruncated || state.json.data().count > maximumContextBytes
        members["state"] = isTooLarge ? .string("left out because it is too large") : state.json
    }
    let kept = recentActivityThatFits(activity)
    if !kept.isEmpty { members["activity"] = .array(kept) }
    guard !members.isEmpty else { return nil }
    let json = JSONValue.object(members).text().replacingOccurrences(of: "<", with: "\\u003c")
    return "<card-data>\n\(json)\n</card-data>"
}

private func recentActivityThatFits(_ activity: [AgentActivity]) -> [JSONValue] {
    var remaining = maximumContextBytes
    var kept: [JSONValue] = []
    for entry in activity.reversed() {
        let written = [entry.json, entry.shortened.json].first { $0.data().count <= remaining }
        guard let written else { continue }
        remaining -= written.data().count
        kept.insert(written, at: 0)
    }
    return kept
}

private let maximumReportedDiagnostics = 8

func repairRequest(for diagnostics: [Diagnostic], in source: String) -> String {
    let lines = source.split(separator: "\n", omittingEmptySubsequences: false)
    let problems = diagnostics.prefix(maximumReportedDiagnostics).map { diagnostic in
        let suggestion = diagnostic.alternative.map { ". Instead: \($0)" } ?? ""
        let problem = "- Line \(diagnostic.line): \(diagnostic.code.rawValue), \(diagnostic.item)\(suggestion)"
        guard lines.indices.contains(diagnostic.line - 1) else { return problem }
        return "\(problem)\n  `\(lines[diagnostic.line - 1].trimmingCharacters(in: .whitespaces).prefix(200))`"
    }
    return """
    The card did not compile, so the user has not seen it:

    \(problems.joined(separator: "\n"))

    Write the whole card again with these problems fixed. Answer with the card block only.
    """
}

let plainTextRequest = "The card still does not compile. Answer the user's last message in plain text, without a card and without mentioning this problem."
