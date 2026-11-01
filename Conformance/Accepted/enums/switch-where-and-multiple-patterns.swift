enum Event {
    case tap(Int, Int)
    case key(String)
    case scroll(Double)
    case quit
    case pause
    case resume
}
func classify(_ event: Event) -> String {
    switch event {
    case .tap(let x, let y) where x == y:
        return "diagonal tap \(x)"
    case .tap(let x, _) where x < 0:
        return "left tap"
    case .tap(let x, let y):
        return "tap \(x),\(y)"
    case .key(let text) where text.isEmpty:
        return "empty key"
    case .key(let text) where text == "q" || text == "Q":
        return "quit key"
    case .key(let text):
        return "key \(text)"
    case .scroll(let amount) where amount > 100:
        return "fast scroll"
    case .scroll(let amount) where amount < 0:
        return "reverse scroll \(amount)"
    case .scroll:
        return "scroll"
    case .quit, .pause:
        return "stop-like"
    case .resume:
        return "resume"
    }
}
let events: [Event] = [
    .tap(2, 2), .tap(-1, 5), .tap(3, 4), .key(""), .key("q"), .key("Q"), .key("z"),
    .scroll(500), .scroll(-2.5), .scroll(10), .quit, .pause, .resume
]
for event in events {
    print(classify(event))
}
