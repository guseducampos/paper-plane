struct Tags {
    var tags: Set<String> = [] {
        didSet { print(tags.count) }
    }
}

var value = Tags()
value.tags.insert("a")
