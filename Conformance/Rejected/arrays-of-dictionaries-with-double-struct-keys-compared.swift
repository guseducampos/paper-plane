struct Point: Hashable {
    var x: Double
}
let p: [Point: String] = [Point(x: Double.nan): "a"]
let q = p
print([p] == [q])
