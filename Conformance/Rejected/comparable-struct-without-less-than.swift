struct Version: Comparable {
    let major: Int
}
print(Version(major: 1) == Version(major: 1))
