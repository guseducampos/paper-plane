func run(_ body: () -> Int) -> Int {
    body()
}

func run(_ body: () -> String) -> String {
    body()
}

let value: Int = run {
        defer { print("defer 0") }
        defer { print("defer 1") }
        defer { print("defer 2") }
        defer { print("defer 3") }
        defer { print("defer 4") }
        defer { print("defer 5") }
        defer { print("defer 6") }
        defer { print("defer 7") }
        defer { print("defer 8") }
        defer { print("defer 9") }
        defer { print("defer 10") }
        defer { print("defer 11") }
        defer { print("defer 12") }
        defer { print("defer 13") }
        defer { print("defer 14") }
        defer { print("defer 15") }
        defer { print("defer 16") }
        defer { print("defer 17") }
        defer { print("defer 18") }
        defer { print("defer 19") }
        return 7
}
print(value)

let text: String = run {
        defer { print("defer 0") }
        defer { print("defer 1") }
        defer { print("defer 2") }
        defer { print("defer 3") }
        defer { print("defer 4") }
        defer { print("defer 5") }
        defer { print("defer 6") }
        defer { print("defer 7") }
        defer { print("defer 8") }
        defer { print("defer 9") }
        defer { print("defer 10") }
        defer { print("defer 11") }
        defer { print("defer 12") }
        defer { print("defer 13") }
        defer { print("defer 14") }
        defer { print("defer 15") }
        defer { print("defer 16") }
        defer { print("defer 17") }
        defer { print("defer 18") }
        defer { print("defer 19") }
        return "seven"
}
print(text)
