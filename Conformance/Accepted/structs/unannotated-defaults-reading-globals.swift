struct Item {
    let name: String
    var count: Int
}

let defaultName = "Ada"
let defaultLimit: Int = 3
let sampleItems = [Item(name: "pen", count: 2), Item(name: "cup", count: 1)]
let featured = Item(name: "lamp", count: 4)
let ratios = [0.5, 1.5]

struct Profile {
    static let size = 7
    var name = defaultName
    var limit = defaultLimit
    var items = sampleItems
    var pick = featured
    var weights = ratios
    var greeting = "Hi \(defaultName)"
    var side = size
}

var profile = Profile()
profile.limit += 1
profile.items.append(Item(name: "box", count: 9))
print(profile.name, profile.limit, profile.items.count, profile.pick.name, profile.weights, profile.greeting, profile.side)
print(Profile(name: "Grace").name)
