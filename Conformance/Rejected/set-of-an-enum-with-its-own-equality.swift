enum Size: Hashable {
    case small, large

    static func == (l: Size, r: Size) -> Bool { true }
}

let s: Set<Size> = [.small, .large]
print(s.count)
