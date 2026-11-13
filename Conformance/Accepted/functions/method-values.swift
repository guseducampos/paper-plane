struct Counter {
    let start: Int

    func next(_ step: Int) -> Int {
        start + step
    }

    func describe() -> String {
        "counter \(start)"
    }

    func run() {
        let step = next
        let text = describe
        print(step(2), step(5))
        print(text())
    }
}

Counter(start: 10).run()
