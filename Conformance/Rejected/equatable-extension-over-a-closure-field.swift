struct Action {
    let run: () -> Void
}

extension Action: Equatable {}
print("never")
