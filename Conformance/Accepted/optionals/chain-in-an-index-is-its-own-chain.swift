struct B { var c: Int }
let b: B? = nil
var xs = [0, 0]
xs[b?.c ?? 1] = 5
print(xs)
let arr: [Int]? = [1, 2]
print(arr?[b?.c ?? 0] ?? -1)
var ys: [Int]? = [0, 0]
ys?[b?.c ?? 1] = 7
print(ys ?? [])
