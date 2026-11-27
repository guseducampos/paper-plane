import SwiftUI

struct Failure: Error {}

func add(_ list: inout [Int]) throws {
    list.append(1)
    throw Failure()
}

struct Counter {
    var count = 0
    mutating func bump() throws {
        count += 1
        throw Failure()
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

struct Outer {
    var holder = Holder() {
        didSet { print("outer did", holder.items.count) }
    }
    var copied = Holder() {
        didSet { print("copied did", oldValue.items.count, copied.items.count) }
    }
}

final class Store {
    var items: [Int] = [] {
        didSet { print("store did", items.count) }
    }
}

@Observable
final class Tracked {
    var items: [Int] = [] {
        didSet { print("tracked did", items.count) }
    }
}

func add2(_ list: inout [Int]) {
    list.append(5)
}

func run() {
    var holder = Holder()
    do { try add(&holder.items) } catch { print("caught", holder.items.count) }
    do { try holder.counter.bump() } catch { print("caught", holder.counter.count) }
    try? add(&holder.items)
    print("after try?", holder.items.count)
    var outer = Outer()
    do { try add(&outer.holder.items) } catch { print("caught", outer.holder.items.count) }
    do { try add(&outer.copied.items) } catch { print("caught", outer.copied.items.count) }
    do { try outer.holder.counter.bump() } catch { print("caught", outer.holder.counter.count) }
    add2(&outer.holder.items)
    let store = Store()
    do { try add(&store.items) } catch { print("caught", store.items.count) }
    let tracked = Tracked()
    do { try add(&tracked.items) } catch { print("caught", tracked.items.count) }
}
run()
