enum Item {
    case inbox, archive
}
let item: Item? = .inbox
switch item {
case .inbox: print("inbox")
case .archive: print("archive")
}
