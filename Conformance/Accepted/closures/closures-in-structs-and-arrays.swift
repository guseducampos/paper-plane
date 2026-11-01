struct Operation {
    let name: String
    let apply: (Int, Int) -> Int
}
struct Button {
    var title: String
    var onTap: () -> Void
}
let operations = [
    Operation(name: "add", apply: { $0 + $1 }),
    Operation(name: "multiply", apply: { $0 * $1 }),
    Operation(name: "subtract", apply: { $0 - $1 }),
    Operation(name: "left", apply: { a, _ in a })
]
for operation in operations {
    print(operation.name, operation.apply(6, 3))
}
func run() {
    var taps = 0
    var log = ""
    let buttons = [
        Button(title: "a", onTap: { taps += 1 }),
        Button(title: "b", onTap: { taps += 10; log += "b" }),
        Button(title: "c", onTap: { log += "c" })
    ]
    for button in buttons {
        button.onTap()
        button.onTap()
    }
    buttons[1].onTap()
    print(taps, log)
    print(buttons[0].title + buttons[2].title)
}
run()
