struct Box<T> {
    struct Tag {
        let name: String

        func shout() -> String {
            name.uppercased()
        }
    }

    let value: T
    let tag: Tag

    init(value: T, name: String) {
        self.value = value
        self.tag = Tag(name: name)
    }

    func renamed(_ name: String) -> Tag {
        Tag(name: name + "!")
    }
}

let a: Box<Int> = Box(value: 1, name: "a")
let b: Box<String> = Box(value: "x", name: "b")
print(a.tag.name, b.tag.name)
print(a.tag.shout(), b.tag.shout(), a.value, b.value)
print(a.renamed("c").shout(), b.renamed("d").name)
