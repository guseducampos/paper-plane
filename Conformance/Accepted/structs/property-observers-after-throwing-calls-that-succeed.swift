struct Failure: Error {}

func maybe(_ list: inout [Int], fail: Bool) throws {
    list.append(2)
    if fail { throw Failure() }
}

struct Counter {
    var count = 0
    mutating func bumpIf(_ fail: Bool) throws {
        count += 1
        if fail { throw Failure() }
    }
}

struct Holder {
    var items: [Int] = [] {
        didSet { print("holder did", items.count) }
    }
    var counter = Counter() {
        didSet { print("counter did", counter.count) }
    }
}

final class Helper {
    func add(_ list: inout [Int]) throws {
        list.append(3)
    }
    func put(_ value: Int, into list: inout [Int]) throws {
        list.append(value)
        if value < 0 { throw Failure() }
    }
}

func run() {
    var holder = Holder()
    do { try maybe(&holder.items, fail: false) } catch { print("caught") }
    do { try maybe(&holder.items, fail: true) } catch { print("caught", holder.items.count) }
    do { try holder.counter.bumpIf(false) } catch { print("caught") }
    do { try holder.counter.bumpIf(true) } catch { print("caught", holder.counter.count) }
    let helper = Helper()
    do { try helper.add(&holder.items) } catch { print("caught") }
    do { try helper.put(4, into: &holder.items) } catch { print("caught") }
    do { try helper.put(-1, into: &holder.items) } catch { print("caught", holder.items.count) }
}

run()
