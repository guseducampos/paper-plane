struct Point {
    var x: Int
    var y: Int
}
var a: Point? = Point(x: 1, y: 2)
var b = a
b?.x = 10
print(a?.x, b?.x)
a?.y += 5
print(a?.y, b?.y)
var c: Point? = nil
var d = c
d = Point(x: 0, y: 0)
print(c?.x, d?.x)
if let unwrapped = a {
    var editable = unwrapped
    editable.x = 777
    print(editable.x, unwrapped.x, a?.x)
}
if let unwrapped = a {
    a?.x = 5
    print(unwrapped.x, a?.x)
}
var list: [Point?] = [a, nil]
list[0]?.x = -9
list[1] = list[0]
list[1]?.y = -8
print(list[0]?.x, list[0]?.y, list[1]?.x, list[1]?.y, a?.x, a?.y)
