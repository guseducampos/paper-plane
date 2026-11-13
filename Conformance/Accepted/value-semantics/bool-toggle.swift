struct Task {
    var title: String
    var done: Bool
}

func run() {
    var calls = 0
    func index() -> Int {
        calls += 1
        return 1
    }
    var flag = false
    flag.toggle()
    print(flag)
    flag.toggle()
    print(flag)

    var tasks = [Task(title: "a", done: false), Task(title: "b", done: false)]
    tasks[index()].done.toggle()
    print(tasks[0].done, tasks[1].done, calls)

    var task = Task(title: "c", done: true)
    let copy = task
    task.done.toggle()
    print(task.done, copy.done)

    var maybe: Bool? = true
    maybe?.toggle()
    print(maybe ?? true)
    var none: Bool? = nil
    none?.toggle()
    print(none == nil)
}

run()

var globalFlag = false
let flipGlobal = { globalFlag.toggle() }
flipGlobal()
print(globalFlag)

func boxed() {
    var captured = false
    let flip = { captured.toggle() }
    flip()
    flip()
    flip()
    print(captured)
    var flags = [false, true]
    flags[1].toggle()
    print(flags)
}

boxed()
