struct Adder {
    func add(_ v: Int) -> Int { v + 1 }
}

struct Tools {
    static var made: Adder {
        print("made")
        return Adder()
    }

    static func run() -> [Int] {
        [1, 2, 3].map(Self.made.add)
    }
}

print(Tools.run())
