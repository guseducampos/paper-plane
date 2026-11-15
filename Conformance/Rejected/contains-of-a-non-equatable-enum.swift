enum Event {
    case tap(Int)
    case swipe
}

let events: [Event] = [.swipe]
print(events.contains(.swipe))
