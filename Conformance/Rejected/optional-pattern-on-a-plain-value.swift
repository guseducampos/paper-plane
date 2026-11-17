enum Item {
    case inbox, archive
}
let item = Item.inbox
switch item {
case .inbox?: print("inbox")
default: print("other")
}
