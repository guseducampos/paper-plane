protocol Counter {
    var count: Int { get set }
    var label: String { get }
    mutating func increment()
}

extension Counter {
    func report() -> String { "\(label): \(count)" }
}

struct Clicks: Counter {
    var count = 0
    let label = "clicks"

    mutating func increment() {
        count += 1
    }
}

struct Steps: Counter {
    var stored = 0
    var count: Int {
        get { stored }
        set { stored = newValue * 2 }
    }
    var label: String { "steps" }

    mutating func increment() {
        stored += 10
    }
}

var clicks = Clicks()
clicks.increment()
clicks.increment()
clicks.count += 5
print(clicks.report())
var steps = Steps()
steps.increment()
steps.count = 3
print(steps.report())
var counter: any Counter = Clicks()
counter.increment()
counter.increment()
print(counter.count, counter.report())
