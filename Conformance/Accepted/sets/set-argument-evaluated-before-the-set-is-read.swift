func run() {
    var tags: Set<Int> = [1, 2, 3]
    let pick = { () -> Int in
        tags.remove(1)
        return 2
    }
    print(tags.remove(pick()) ?? -1, tags.sorted())

    var more: Set<Int> = [1, 2, 3]
    let grow = { () -> Int in
        more.insert(9)
        return 9
    }
    print(more.contains(grow()), more.sorted())

    var scores: [String: Int] = ["a": 1]
    let addKey = { () -> String in
        scores["b"] = 2
        return "b"
    }
    print(scores.removeValue(forKey: addKey()) ?? -1, scores.count)

    var table: [String: Int] = ["a": 1]
    let insertAndName = { () -> String in
        table["c"] = 3
        return "c"
    }
    print(table[insertAndName()] ?? -1)

    var base: Set<Int> = [1]
    let extend = { () -> [Int] in
        base.insert(5)
        return [7]
    }
    base.formUnion(extend())
    print(base.sorted())
}

run()
