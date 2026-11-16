final class Tag: Equatable {
    var name = "a"

    static func == (lhs: Tag, rhs: Tag) -> Bool {
        lhs.name == rhs.name
    }
}

print(Tag() == Tag())
