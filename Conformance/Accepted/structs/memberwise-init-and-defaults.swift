struct Settings {
    var volume = 5
    var name = "default"
    var ratio = 1.5
    let id: Int
    var muted = false
}
struct Pair {
    var left: Int
    var right: Int
}
struct Mixed {
    var required: String
    var optional: Int?
    var flag = true
}
let a = Settings(id: 1)
print(a.volume, a.name, a.ratio, a.id, a.muted)
let b = Settings(volume: 9, id: 2)
print(b.volume, b.name, b.id)
let c = Settings(volume: 1, name: "custom", ratio: 0.25, id: 3, muted: true)
print(c.volume, c.name, c.ratio, c.id, c.muted)
let d = Settings(name: "named", id: 4, muted: true)
print(d.volume, d.name, d.muted)
let pair = Pair(left: 3, right: 4)
print(pair.left, pair.right)
let m1 = Mixed(required: "r")
print(m1.required, m1.optional, m1.flag)
let m2 = Mixed(required: "r", optional: 5)
print(m2.optional, m2.flag)
let m3 = Mixed(required: "r", optional: nil, flag: false)
print(m3.optional, m3.flag)
