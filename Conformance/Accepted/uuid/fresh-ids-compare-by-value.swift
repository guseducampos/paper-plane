import SwiftUI

struct Item: Identifiable {
    let id = UUID()
    var name: String
}

struct Draft {
    var id = UUID()
    var title = ""
}

func same(_ first: UUID, _ second: UUID) -> Bool {
    first == second
}

func pick(_ ids: [UUID], at index: Int) -> UUID? {
    index < ids.count ? ids[index] : nil
}

var items = [Item(name: "a"), Item(name: "b"), Item(name: "c")]
let first = items[0]
print(first.id == items[0].id, first.id != items[1].id, items[1].id == items[2].id)
let copy = first
print(copy.id == first.id, same(copy.id, first.id), same(items[1].id, items[2].id))
let fresh = UUID()
print(fresh == UUID(), fresh == fresh, fresh != fresh)
print(items.firstIndex(where: { $0.id == items[2].id }) ?? -1)
print(items.contains(where: { $0.id == fresh }), items.contains { $0.id == first.id })
let ids = items.map { $0.id }
print(ids.contains(items[1].id), ids.contains(fresh), ids.firstIndex(of: items[2].id) ?? -1)
print(ids.first == first.id, ids.last == items[2].id, pick(ids, at: 1) == items[1].id, pick(ids, at: 9) == nil)
items.removeAll { $0.id == first.id }
print(items.count, items.map { $0.name })
var draft = Draft()
let before = draft.id
draft.id = UUID()
print(draft.id == before, Draft().id == Draft().id)
draft.id = before
print(draft.id == before)
var selected: UUID? = nil
print(selected == nil, selected == first.id)
selected = first.id
print(selected == first.id, selected != nil, selected == fresh)
if let chosen = selected {
    print(chosen == first.id)
}
let all: [UUID?] = [first.id, nil, fresh]
print(all.contains(nil), all.contains(fresh), all.firstIndex(of: nil) ?? -1)
