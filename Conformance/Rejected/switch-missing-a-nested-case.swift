enum Smart {
    case today, unread
}
enum Source {
    case smart(Smart)
    case feed(Int)
}
let source = Source.smart(.today)
switch source {
case .smart(.today): print("today")
case .feed: print("feed")
}
