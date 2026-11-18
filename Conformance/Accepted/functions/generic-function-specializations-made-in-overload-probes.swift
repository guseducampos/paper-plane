func identity<T>(_ value: T) -> T { value }

func show(_ value: Int, _ other: Int) -> String { "int \(other)" }

func show(_ value: Int, _ other: String) -> String { "text \(other)" }

struct S1 { let n = 1 }
struct S2 { let n = 2 }
struct S3 { let n = 3 }
struct S4 { let n = 4 }
struct S5 { let n = 5 }
struct S6 { let n = 6 }
struct S7 { let n = 7 }
struct S8 { let n = 8 }
struct S9 { let n = 9 }
struct S10 { let n = 10 }
struct S11 { let n = 11 }
struct S12 { let n = 12 }
struct S13 { let n = 13 }
struct S14 { let n = 14 }
struct S15 { let n = 15 }
struct S16 { let n = 16 }
struct S17 { let n = 17 }
struct S18 { let n = 18 }
struct S19 { let n = 19 }
struct S20 { let n = 20 }
struct S21 { let n = 21 }
struct S22 { let n = 22 }

print(show(identity(S1()).n, 1))
print(show(identity(S2()).n, 2))
print(show(identity(S3()).n, 3))
print(show(identity(S4()).n, 4))
print(show(identity(S5()).n, 5))
print(show(identity(S6()).n, 6))
print(show(identity(S7()).n, 7))
print(show(identity(S8()).n, 8))
print(show(identity(S9()).n, 9))
print(show(identity(S10()).n, 10))
print(show(identity(S11()).n, 11))
print(show(identity(S12()).n, 12))
print(show(identity(S13()).n, 13))
print(show(identity(S14()).n, 14))
print(show(identity(S15()).n, 15))
print(show(identity(S16()).n, 16))
print(show(identity(S17()).n, 17))
print(show(identity(S18()).n, 18))
print(show(identity(S19()).n, 19))
print(show(identity(S20()).n, 20))
print(show(identity(S21()).n, 21))
print(show(identity(S22()).n, 22))
