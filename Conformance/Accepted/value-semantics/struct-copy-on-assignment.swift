struct Point {
    var x: Int
    var y: Int
}
var a = Point(x: 1, y: 2)
var b = a
b.x = 10
print(a.x, a.y, b.x, b.y)
a.y = 20
print(a.x, a.y, b.x, b.y)
let c = b
b.x = 99
print(c.x, b.x)
var d = Point(x: 0, y: 0)
let snapshot = d
d.x += 1
d.y += 1
print(snapshot.x, snapshot.y, d.x, d.y)
d = snapshot
print(d.x, d.y)
var e = a
e = Point(x: e.x + 1, y: e.y + 1)
print(a.x, a.y, e.x, e.y)
var list = [a, b]
list[0].x = -1
print(a.x, list[0].x, list[1].x)
