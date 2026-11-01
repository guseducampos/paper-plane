func lookup(_ key: String) -> Int? {
    if key == "known" {
        return 1
    }
    return nil
}
print("looking up")
print(lookup("known")!)
print(lookup("unknown")!)
print("unreachable")
