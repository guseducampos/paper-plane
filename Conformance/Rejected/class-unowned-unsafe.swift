final class Owner {
    var name = "owner"
}

final class Pet {
    unowned(unsafe) var owner: Owner

    init(owner: Owner) {
        self.owner = owner
    }
}

print(Pet(owner: Owner()).owner.name)
