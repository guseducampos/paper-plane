struct Version: Comparable {
    let major: Int
    let minor: Int

    static func < (lhs: Version, rhs: Version) -> Bool {
        if lhs.major != rhs.major { return lhs.major < rhs.major }
        return lhs.minor < rhs.minor
    }
}

func describe(_ version: Version) -> String {
    "\(version.major).\(version.minor)"
}

let a = Version(major: 1, minor: 2)
let b = Version(major: 1, minor: 10)
print(a < b, a > b, a <= b, a >= b, a == b, a != b)
print(a <= a, a >= a, a < a, a > a)
let versions = [Version(major: 2, minor: 0), Version(major: 1, minor: 5), Version(major: 1, minor: 0), Version(major: 3, minor: 1)]
print(versions.sorted().map(describe))
print(versions.sorted(by: >).map(describe))
print(versions.sorted(by: <=).map(describe))
var copy = versions
copy.sort()
print(copy.map(describe))
copy.sort(by: >)
print(copy.map(describe))
print(versions.min().map(describe) ?? "none", versions.max().map(describe) ?? "none")
print(versions.min(by: >).map(describe) ?? "none", versions.max(by: <).map(describe) ?? "none")
print(describe(min(a, b)), describe(max(a, b)))
let empty: [Version] = []
print(empty.min() == nil, empty.sorted().isEmpty)
print(versions.contains(Version(major: 1, minor: 5)), versions.firstIndex(of: Version(major: 3, minor: 1)) ?? -1)
