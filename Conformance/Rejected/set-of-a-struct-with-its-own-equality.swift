struct Tag: Hashable {
    let name: String

    static func == (lhs: Tag, rhs: Tag) -> Bool {
        lhs.name.lowercased() == rhs.name.lowercased()
    }
}

let tags: Set<Tag> = [Tag(name: "a"), Tag(name: "A")]
print(tags.count)
