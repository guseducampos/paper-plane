enum Smart: String, CaseIterable {
    case today, unread, starred
}

enum Source {
    case smart(Smart)
    case feed(Int)
}

enum Item: Equatable {
    case inbox
    case archive
    case folder(String)
}

func title(_ source: Source) -> String {
    switch source {
    case .smart(.today): "Today"
    case .smart(.unread): "Unread"
    case .smart(.starred): "Starred"
    case .feed(let id): "Feed \(id)"
    }
}

func describe(_ item: Item?) -> String {
    switch item {
    case .inbox: return "inbox"
    case .some(.archive): return "archive"
    case .folder(let name): return "folder \(name)"
    case nil: return "nothing"
    }
}

func letter(_ text: String?) -> String {
    switch text {
    case "a"?: return "first"
    case "b": return "second"
    case let other?: return "other \(other)"
    case .none: return "none"
    }
}

func number(_ value: Int?) -> String {
    switch value {
    case .some(0): return "zero"
    case .some(let n) where n < 0: return "negative"
    case .some(1...9): return "digit"
    case .some: return "big"
    case .none: return "missing"
    }
}

func nested(_ value: Source?) -> String {
    switch value {
    case .smart(.today)?, .smart(.unread)?: return "fresh"
    case .smart: return "smart"
    case .feed: return "feed"
    case nil: return "none"
    }
}

func flags(_ pair: Bool?) -> String {
    switch pair {
    case true?: return "yes"
    case false?: return "no"
    case nil: return "unknown"
    }
}

print(Smart.allCases.map { title(.smart($0)) }, title(.feed(3)))
print(describe(.inbox), describe(.archive), describe(.folder("work")), describe(nil))
print(letter("a"), letter("b"), letter("c"), letter(nil))
print(number(0), number(-4), number(5), number(42), number(nil))
print(nested(.smart(.today)), nested(.smart(.unread)), nested(.smart(.starred)), nested(.feed(1)), nested(nil))
print(flags(true), flags(false), flags(nil))
let docs: Item? = .folder("docs")
if case .folder(let name)? = docs {
    print("found \(name)")
}
let inbox: Item? = .inbox
if case .some(.inbox) = inbox {
    print("inbox again")
}
let maybe: Item? = nil
if case nil = maybe {
    print("still nil")
}
let value: Int? = 3
if case let number? = value {
    print(number)
}
enum Load {
    case idle
    case busy
}
let load: Load? = .idle
if case .idle? = load {
    print("idle")
}
if case .busy = load {
    print("busy")
} else {
    print("not busy")
}
enum Progress {
    case loading(Int?)
    case idle
}
for state in [Progress.loading(3), .loading(nil), .idle] {
    if case .loading(let percent?) = state {
        print("at \(percent)")
    } else if case .loading(nil) = state {
        print("starting")
    } else {
        print("idle")
    }
}
