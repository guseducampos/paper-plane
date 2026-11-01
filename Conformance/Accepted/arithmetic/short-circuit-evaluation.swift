func run() {
    var trace = ""
    func record(_ label: String, _ result: Bool) -> Bool {
        trace += label
        return result
    }
    let andShortCircuit = record("A", false) && record("B", true)
    print(andShortCircuit, trace)
    trace = ""
    let andBoth = record("A", true) && record("B", true)
    print(andBoth, trace)
    trace = ""
    let orShortCircuit = record("A", true) || record("B", false)
    print(orShortCircuit, trace)
    trace = ""
    let orBoth = record("A", false) || record("B", false)
    print(orBoth, trace)
    trace = ""
    let chain = record("A", true) && record("B", false) && record("C", true)
    print(chain, trace)
    trace = ""
    let mixed = record("A", false) || record("B", true) && record("C", false) || record("D", true)
    print(mixed, trace)
    trace = ""
    let ternary = record("C", true) ? record("T", true) : record("F", false)
    print(ternary, trace)
    trace = ""
    let ternaryElse = record("C", false) ? record("T", true) : record("F", false)
    print(ternaryElse, trace)
    trace = ""
    let notEvaluated = !record("N", true)
    print(notEvaluated, trace)
}
run()
