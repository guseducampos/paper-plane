func base() -> [Int] {
    print("base")
    return [1, 2]
}

func transform() -> (Int) -> Int {
    print("transform")
    return { $0 * 10 }
}

func predicate() -> (Int) -> Bool {
    print("predicate")
    return { $0 > 1 }
}

print(base().map(transform()))
print(base().filter(predicate()))
print(base().contains(where: predicate()))
