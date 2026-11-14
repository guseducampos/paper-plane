struct Task {
    var title: String
    var done: Bool
}

var values = [1, 2, 3]
values.insert(0, at: 0)
values.insert(9, at: values.count)
values.insert(5, at: 2)
print(values)
print(values.remove(at: 2))
print(values)
print(values.removeFirst())
print(values)
values.removeAll()
print(values, values.isEmpty)

var names = ["a", "b", "c", "d"]
names.remove(at: 1)
names.insert("z", at: 1)
print(names)
names.removeAll { $0 == "z" || $0 == "d" }
print(names)

var tasks = [Task(title: "x", done: true), Task(title: "y", done: false), Task(title: "z", done: true)]
tasks.removeAll(where: { $0.done })
print(tasks.count, tasks[0].title)
tasks.insert(Task(title: "w", done: false), at: 0)
let removed = tasks.remove(at: 1)
print(removed.title, tasks.map { $0.title })

var copy = names
copy.insert("q", at: 0)
print(names, copy)
var grid = [[1, 2], [3]]
grid[0].insert(7, at: 1)
grid[1].remove(at: 0)
print(grid)
