func c(_ z: Int = 1) -> Int { z + 2 }
func a(_ x: Int = c()) -> Int { x }
func b(_ y: Int = c()) -> Int { y }
func p(_ x: Int = q()) -> Int { x }
func q(_ n: Int = 0) -> Int { n > 0 ? p(n) : 3 }
print(a(), a(), b(), p())
