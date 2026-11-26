struct Action: Comparable {
    let order: Int
    let run: () -> Void

    static func < (lhs: Action, rhs: Action) -> Bool {
        lhs.order < rhs.order
    }
}
print("never")
