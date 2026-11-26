protocol Named {
    var name: String { get }
}

extension Named {
    func title() -> String { "Named " + name }
}

struct Robot: Named {
    var name: String { "robot" }
    func title() -> String { "Robot" }
}

func titleOf<T: Named>(_ item: T) -> String {
    item.title()
}
print(titleOf(Robot()))
