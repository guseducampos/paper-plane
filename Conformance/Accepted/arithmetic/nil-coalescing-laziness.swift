func run() {
    var evaluations = 0
    func fallback() -> Int {
        evaluations += 1
        return 100
    }
    let present: Int? = 5
    let absent: Int? = nil
    print(present ?? fallback())
    print(evaluations)
    print(absent ?? fallback())
    print(evaluations)
    print(absent ?? absent ?? fallback())
    print(evaluations)
    print(present ?? absent ?? fallback())
    print(evaluations)
    let chained: Int? = absent ?? present
    print(chained)
    let stillOptional: Int? = absent ?? absent
    print(stillOptional)
}
run()
