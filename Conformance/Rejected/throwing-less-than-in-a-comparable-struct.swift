struct Version: Comparable {
    let major: Int
    static func < (lhs: Version, rhs: Version) throws -> Bool { lhs.major < rhs.major }
}
let sorted = [Version(major: 2), Version(major: 1)].sorted()
print(sorted[0].major)
