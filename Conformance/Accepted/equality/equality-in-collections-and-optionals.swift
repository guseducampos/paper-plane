struct Tag: Equatable {
    let name: String
    var count: Int
}

enum Filter: Hashable {
    case all
    case tag(String)
    case minimum(Int)
}

var tags = [Tag(name: "a", count: 1), Tag(name: "b", count: 2), Tag(name: "a", count: 1)]
let needle = Tag(name: "b", count: 2)
print(tags.contains(needle), tags.contains(Tag(name: "c", count: 0)))
print(tags.firstIndex(of: Tag(name: "a", count: 1)) ?? -1, tags.firstIndex(of: needle) ?? -1, tags.firstIndex(of: Tag(name: "z", count: 0)) ?? -1)
print(tags.filter { $0 == tags[0] }.count, tags.first(where: { $0 != tags[0] })?.name ?? "none")
tags.removeAll { $0 == Tag(name: "a", count: 1) }
print(tags.count, tags.map { $0.name })
let maybe: Tag? = needle
let none: Tag? = nil
print(maybe == needle, maybe == none, none == nil, none == Tag(name: "b", count: 2), maybe != nil)
let filters: [Filter] = [.all, .tag("swift"), .minimum(3)]
print(filters.contains(.tag("swift")), filters.contains(.tag("rust")), filters.firstIndex(of: .minimum(3)) ?? -1)
print([Filter.all, .tag("x")] == [.all, .tag("x")], [Filter.all] == [.all, .all], [Filter.all] != [.minimum(1)])
let grid = [[tags[0]], []]
print(grid == [[Tag(name: "b", count: 2)], []], grid == [[], []])
let optionalFilters: [Filter?] = [nil, .all]
print(optionalFilters.contains(nil), optionalFilters.contains(.all), optionalFilters.contains(.tag("x")))
var current: Filter? = .minimum(2)
print(current == .minimum(2), current == .minimum(3), current == nil)
current = nil
print(current == .all, current == nil)
