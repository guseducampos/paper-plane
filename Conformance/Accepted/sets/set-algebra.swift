let a: Set = [1, 2, 3, 4]
let b: Set<Int> = [3, 4, 5]

print(a.union(b).sorted())
print(a.intersection(b).sorted())
print(a.subtracting(b).sorted())
print(a.symmetricDifference(b).sorted())
print(a.union([9, 9, 1]).sorted())
print(a.isSubset(of: b), Set([3, 4]).isSubset(of: a), a.isSuperset(of: [1, 2]), a.isDisjoint(with: [7, 8]))
print(a == Set([4, 3, 2, 1]), a == b, a != b)

var c = a
c.formUnion(b)
print(c.sorted(), a.sorted())
c.subtract([1, 2])
print(c.sorted())
c.formIntersection([4, 5, 6])
print(c.sorted())
c.formSymmetricDifference([5, 7])
print(c.sorted())

struct Profile {
    var tags: Set<String> = []
}
var profile = Profile()
profile.tags.insert("new")
profile.tags.insert("new")
profile.tags.formUnion(["old", "gold"])
print(profile.tags.sorted(), profile.tags.count)
var profiles = [Profile(), Profile()]
var index = 1
profiles[index].tags.insert("second")
print(profiles.map { $0.tags.count })
