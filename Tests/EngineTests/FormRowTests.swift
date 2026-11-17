import Engine
import EngineBytecode
import EngineVM
import Testing

private func formSession(_ body: String) -> ProgramSession? {
    guard case .compiled(let compiled) = compileProgram(source: "import SwiftUI\n\n" + body) else { return nil }
    return ProgramSession(compiled)
}

private func trapReason(_ outcome: ViewOutcome) -> String? {
    if case .trapped(let trap) = outcome { return trap.reason }
    return nil
}

private func isRendered(_ outcome: ViewOutcome) -> Bool {
    if case .rendered = outcome { return true }
    return false
}

private func doublingRows(depth: Int, wrapper: String) -> String {
    """
    struct Rows: View {
        let depth: Int

        var body: some View {
            if depth == 0 {
                Text("row")
            } else {
                Group {
                    Rows(depth: depth - 1)
                    Rows(depth: depth - 1)
                }\(wrapper)
            }
        }
    }

    struct ContentView: View {
        var body: some View {
            Form {
                Rows(depth: \(depth))
            }
            .formStyle(.grouped)
        }
    }
    """
}

@Test(arguments: ["", ".padding(0)", ".tag(1)"])
func rowsDoublingThroughGroupsInAFormStopAtTheRowLimit(wrapper: String) throws {
    let allowed = try #require(formSession(doublingRows(depth: 7, wrapper: wrapper)))
    #expect(isRendered(allowed.outcome))
    _ = allowed.close()
    let tooMany = try #require(formSession(doublingRows(depth: 10, wrapper: wrapper)))
    #expect(trapReason(tooMany.outcome) == TrapReason.formTooLarge.message)
    _ = tooMany.close()
}

@Test func writtenOutRowsInSectionsCountTowardTheRowLimit() throws {
    let rows = (0..<120).map { "Text(\"row \($0)\")" }
    func program(sections: Int) -> String {
        let body = (0..<sections).map { _ in "Section { Group { \(rows.prefix(60).joined(separator: "; ")) }; Group { \(rows.suffix(60).joined(separator: "; ")) } }" }
        return """
        struct ContentView: View {
            var body: some View {
                Form {
                    \(body.joined(separator: "\n            "))
                }
                .formStyle(.grouped)
            }
        }
        """
    }
    let allowed = try #require(formSession(program(sections: 1)))
    #expect(isRendered(allowed.outcome))
    _ = allowed.close()
    let tooMany = try #require(formSession(program(sections: 2)))
    #expect(trapReason(tooMany.outcome) == TrapReason.formTooLarge.message)
    _ = tooMany.close()
}

@Test func optionsOfAPickerOrMenuAndPartsOfARowAreNotFormRows() throws {
    let session = try #require(formSession("""
    struct ContentView: View {
        @State private var year = 2000

        var body: some View {
            Form {
                Picker("Year", selection: $year) {
                    ForEach(1900...2100, id: \\.self) { year in
                        Text(verbatim: "\\(year)").tag(year)
                    }
                }
                Menu("Years") {
                    ForEach(1900...2100, id: \\.self) { year in
                        Button(String(year)) {}
                    }
                }
                ForEach(0..<150, id: \\.self) { row in
                    HStack {
                        Image(systemName: "star")
                        Text("row \\(row)")
                        Spacer()
                        Text("detail")
                    }
                    .padding(2)
                }
            }
            .formStyle(.grouped)
        }
    }
    """))
    #expect(isRendered(session.outcome), "\(String(describing: trapReason(session.outcome)))")
    _ = session.close()
}

@Test(arguments: ["placeholder", "content"])
func rowsInsideAnAsyncImageCountTowardTheRowLimit(part: String) throws {
    let rows = "ForEach(0..<1000, id: \\.self) { Text(\"row \\($0)\") }"
    let content = part == "content" ? "image; \(rows)" : "image"
    let placeholder = part == "placeholder" ? rows : "ProgressView()"
    let session = try #require(formSession("""
    struct ContentView: View {
        var body: some View {
            Form {
                AsyncImage(url: nil) { image in
                    \(content)
                } placeholder: {
                    \(placeholder)
                }
            }
            .formStyle(.grouped)
        }
    }
    """))
    #expect(trapReason(session.outcome) == TrapReason.formTooLarge.message)
    _ = session.close()
}
