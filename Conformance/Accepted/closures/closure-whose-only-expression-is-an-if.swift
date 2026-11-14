let flag = true
let pick = { if flag { 1 } else { 2 } }
print(pick())
let name = { (value: Int) in
    switch value {
    case 0: "zero"
    default: "many"
    }
}
print(name(0), name(3))
var count = 0
let bump = { count += 1 }
let run = { if flag { bump() } else { print("no") } }
run()
print(count)
let labels = [1, 2].map { if $0 > 1 { "big" } else { "small" } }
print(labels)
