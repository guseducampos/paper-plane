struct Counter {
    func next() -> Int { 1 }
    func next(_ step: Int) -> Int { step }
    func run() {
        let f = next
        _ = f
    }
}

Counter().run()
