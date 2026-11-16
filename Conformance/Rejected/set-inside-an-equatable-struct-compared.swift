struct Profile: Equatable {
    var tags: Set<String>
}

print(Profile(tags: ["a"]) == Profile(tags: ["a"]))
