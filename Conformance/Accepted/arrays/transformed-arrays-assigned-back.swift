var tasks = [3, 1, 2]
tasks = tasks.reversed()
print(tasks)
tasks = tasks.sorted()
print(tasks)
tasks = tasks.filter { $0 > 1 }
print(tasks)
tasks = tasks.map { $0 * 2 }
print(tasks)
tasks = Array(tasks.dropFirst())
print(tasks)
tasks = [5, 6, 7, 8]
tasks = Array(tasks.prefix(3))
print(tasks)
tasks = Array(tasks.suffix(2))
print(tasks)
var names = ["b", "a", "c"]
names = names.reversed()
print(names)
names = names.shuffled().sorted()
print(names)
func total(_ values: [Int]) -> Int { values.reduce(0, +) }
print(total(tasks.reversed()))
let backwards: [Int] = [1, 2].reversed()
print(backwards)
