protocol Animal {
    var sound: String { get }
}

struct Dog: Animal {
    let name: String
    var sound: String { "woof" }
}

struct Cat: Animal {
    var sound: String { "meow" }
}

let animals: [any Animal] = [Dog(name: "Rex"), Cat(), Dog(name: "Bo")]
for animal in animals {
    if let dog = animal as? Dog {
        print("dog", dog.name, dog.sound)
    } else {
        print("other", animal.sound, animal is Cat, animal is Dog)
    }
}
print(animals.compactMap { $0 as? Dog }.map(\.name))
print(animals.filter { $0 is Cat }.count)
