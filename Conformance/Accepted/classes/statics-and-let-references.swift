final class Settings {
    static let defaultName = "Untitled"

    var name: String
    let id: Int
    var tags: [String] = []

    init() {
        id = 1
        name = Settings.defaultName
    }

    init(name: String, id: Int = 2) {
        self.id = id
        self.name = name
    }

    func rename(_ newName: String) {
        name = newName
        tags.append(newName.lowercased())
    }
}

let settings = Settings()
settings.rename("Alpha")
settings.rename("Beta")
print(settings.name, settings.id, settings.tags)
let named = Settings(name: "Gamma")
print(named.name, named.id)

func update(_ target: Settings) {
    target.name += "!"
}
update(named)
print(named.name)

var optional: Settings? = nil
print(optional?.name ?? "nil")
optional = named
optional?.rename("Delta")
print(named.name, optional!.tags)
