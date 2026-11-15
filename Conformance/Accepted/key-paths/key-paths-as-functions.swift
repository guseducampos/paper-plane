struct Owner {
    let name: String
    var age: Int
}

struct Task {
    let title: String
    var isDone: Bool
    var note: String?
    var owner: Owner
    var votes: Int

    var shout: String {
        print("shout \(title)")
        return title.uppercased()
    }

    var isLong: Bool { title.count > 4 }
}

let tasks = [
    Task(title: "Write", isDone: true, note: "draft", owner: Owner(name: "Ada", age: 36), votes: 3),
    Task(title: "Read", isDone: false, note: nil, owner: Owner(name: "Grace", age: 45), votes: 5),
    Task(title: "Review", isDone: true, note: "soon", owner: Owner(name: "Alan", age: 41), votes: 0),
]

print(tasks.map(\.title))
print(tasks.filter(\.isDone).count, tasks.filter(\.isLong).map(\.title))
print(tasks.compactMap(\.note))
print(tasks.contains(where: \.isDone), tasks.allSatisfy(\.isDone), tasks.allSatisfy(\.isLong))
print(tasks.first(where: \.isLong)?.title ?? "none")
print(tasks.map(\.owner.name), tasks.map(\.owner.age).reduce(0, +))
print(tasks.map(\.votes).reduce(0, +), tasks.map(\.votes).max() ?? 0)
print(tasks.map(\.shout))
print(tasks.map(\.self).count, [1, 2, 3].map(\.self))
print(tasks.map(\Task.title), tasks.filter(\Task.isDone).map(\Task.owner.name))
print(tasks.map(\.title.count), tasks.map(\.note).count)
print([[1, 2], [3]].map(\.count), ["a", "bb"].map(\.isEmpty))
let titles: [String] = tasks.map(\.title)
print(titles.joined(separator: ", "))

func apply(_ transform: (Task) -> String, to items: [Task]) -> [String] {
    items.map(transform)
}

print(apply(\.title, to: tasks))
let pick: (Task) -> Int = \.votes
print(tasks.map(pick))
