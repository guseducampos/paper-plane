import Engine

let result = runProgram(source: "print(6 * 7)")
guard case .completed = result.outcome, result.output == "42\n" else {
    fatalError("Unexpected result: \(result)")
}
guard case .rejected(let diagnostics) = runProgram(source: "actor Counter {}").outcome,
      diagnostics.first?.code == .unsupportedSyntax else {
    fatalError("Expected an unsupported actor diagnostic")
}
print(result.output, terminator: "")
