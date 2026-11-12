struct B { var c = 0 }
struct A { var b: B? = B(); var x = 1 }
func run() {
    var a: A? = A()
    a?.b?.c = a!.x
    print(a!.b!.c)
}
run()
