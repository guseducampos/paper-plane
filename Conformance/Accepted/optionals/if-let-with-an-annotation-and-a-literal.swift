if let x: Double = [1, 2].first {
    print(x)
}
let fallback: [Double] = []
if let y: Double = fallback.first ?? [4].first {
    print(y)
}
