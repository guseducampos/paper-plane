import SwiftUI

struct Failure: Error {}
struct Other: Error {}

func add(_ list: inout [Int]) throws {
    list.append(1)
    throw Failure()
}
func check() throws {}
func fail() throws { throw Other() }

struct Holder {
    var items: [Int] = [] {
        willSet {
            do { try check(); print("check passed") } catch { print("check failed") }
            _ = try? check()
            do { try fail() } catch { print("inner caught other", error is Other) }
        }
    }
    var log: [Int] = [] {
        didSet {
            print("log did", oldValue.count, log.count)
            do { try check(); print("log check passed") } catch { print("log check failed") }
        }
    }
    var nested: [Int] = [] {
        willSet {
            var other = Holder()
            do { try add(&other.log) } catch { print("nested caught", error is Failure) }
        }
    }
}

final class Store {
    var items: [Int] = [] {
        willSet {
            do { try fail() } catch { print("store inner", error is Other) }
        }
    }
}

@Observable
final class Tracked {
    var items: [Int] = [] {
        didSet {
            do { try fail() } catch { print("tracked inner", error is Other) }
        }
    }
}

func run() {
    var holder = Holder()
    do { try add(&holder.items); print("no error") } catch { print("caught", holder.items.count, error is Failure) }
    do { try add(&holder.log); print("no error") } catch { print("caught", holder.log.count, error is Failure) }
    do { try add(&holder.nested); print("no error") } catch { print("caught", holder.nested.count, error is Failure) }
    let store = Store()
    do { try add(&store.items); print("no error") } catch { print("caught", store.items.count, error is Failure) }
    let tracked = Tracked()
    do { try add(&tracked.items); print("no error") } catch { print("caught", tracked.items.count, error is Failure) }
    if (try? add(&holder.items)) == nil { print("try? nil", holder.items.count) }
}
run()
