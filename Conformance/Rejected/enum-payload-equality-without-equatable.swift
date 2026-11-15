enum Event {
    case tap(Int)
    case swipe
}

print(Event.tap(1) != .swipe)
