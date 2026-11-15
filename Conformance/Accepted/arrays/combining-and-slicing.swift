let answers = ["a", "b"] + ["c"]
print(answers, answers + [], [Int]() + [1])
var queue = [1, 2]
queue += [3, 4]
queue.append(contentsOf: [5])
queue.append(contentsOf: queue)
print(queue)
print(Array(repeating: 0, count: 3), Array(repeating: "x", count: 0), Array(repeating: [1], count: 2))
let filled: [Double] = Array(repeating: 1, count: 2)
print(filled)
let items = [10, 20, 30, 40, 50]
print(Array(items.prefix(3)), Array(items.suffix(2)), Array(items.dropFirst()), Array(items.dropLast(2)), Array(items.prefix(9)))
print(items.prefix(2), items.dropFirst(4), items.prefix(0).isEmpty, items.suffix(3).count, items.prefix(2).first ?? 0, items.dropFirst().last ?? 0)
for (offset, value) in items.dropFirst(3).enumerated() {
    print(offset, value)
}
for value in items.prefix(2) {
    print("first two", value)
}
print(items.prefix(3).map { $0 / 10 }, items.dropFirst().filter { $0 > 20 }, items.suffix(2).reduce(0, +))
print(Array(items.reversed()), items.reversed().map { $0 + 1 }, items.reversed().first ?? 0)
for value in items.reversed() where value > 30 {
    print("descending", value)
}
print(items.reversed().prefix(2).map { $0 }, Array(items.prefix(4).reversed()), items.dropLast().reversed().count)
let nested = [[1, 2], [3], []]
print(nested.flatMap { $0 }, nested.flatMap { $0.map { $0 * 2 } }, items.count { $0 > 25 }, items.count(where: { $0 < 0 }))
struct Workout { let name: String; let sets: [Int] }
let workouts = [Workout(name: "a", sets: [5, 5]), Workout(name: "b", sets: [3])]
print(workouts.flatMap(\.sets), workouts.flatMap(\.sets).reduce(0, +), workouts.map(\.sets.count).reduce(0, +))
var letters = ["a", "b", "c", "d"]
letters.swapAt(0, 3)
letters.swapAt(1, 1)
letters.swapAt(9, 9)
print(letters)
letters.removeFirst(2)
print(letters)
letters.removeLast(1)
print(letters)
letters.removeFirst(0)
print(letters, items.lastIndex(of: 30) ?? -1, items.lastIndex { $0 < 35 } ?? -1, items.lastIndex(of: 7) == nil)
var scores = [3, 1, 2]
scores.sort()
print(scores)
scores.sort(by: >)
print(scores)
var people = ["bo", "al", "cy"]
people.sort { $0 < $1 }
print(people, people.min(by: { $0.count < $1.count }) ?? "")
