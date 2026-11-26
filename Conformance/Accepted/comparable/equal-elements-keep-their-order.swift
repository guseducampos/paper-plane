struct Job: Comparable {
    let priority: Int
    let name: String

    static func < (lhs: Job, rhs: Job) -> Bool {
        lhs.priority < rhs.priority
    }
}

let jobs = [
    Job(priority: 2, name: "a"), Job(priority: 1, name: "b"), Job(priority: 2, name: "c"),
    Job(priority: 1, name: "d"), Job(priority: 3, name: "e"), Job(priority: 2, name: "f"),
    Job(priority: 1, name: "g"), Job(priority: 3, name: "h"), Job(priority: 2, name: "i"),
]
print(jobs.sorted().map(\.name))
print(jobs.sorted(by: >).map(\.name))
var mutable = jobs
mutable.sort()
print(mutable.map(\.name))
print(jobs.min()?.name ?? "", jobs.max()?.name ?? "")
let first = Job(priority: 5, name: "first")
let second = Job(priority: 5, name: "second")
print(min(first, second).name, max(first, second).name)
print(first == second, first < second, first <= second, first >= second)
