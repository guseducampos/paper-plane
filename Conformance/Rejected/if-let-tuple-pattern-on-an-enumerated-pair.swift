let names = ["a", "b"]
if let (index, name) = Array(names.enumerated()).first {
    print(index, name)
}
