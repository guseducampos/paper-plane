print(1 < 2, 1 <= 1, 2 > 3, 3 >= 3, 4 == 4, 4 != 4)
print(-1 < 0, -5 < -3, -5 > -3)
print(1.5 < 2.5, 2.0 == 2.0, 0.1 + 0.2 == 0.3, 0.1 + 0.2 != 0.3)
print(true == true, true != false, false == false)
print("apple" < "banana", "apple" == "apple", "apple" != "Apple")
print("a" < "B", "B" < "a", "Z" < "a")
print("abc" < "abd", "abc" < "abcd", "" < "a")
print("10" < "9", "apple" <= "apple", "b" >= "a")
func nan() -> Double {
    return 0.0 / 0.0
}
print(nan() == nan(), nan() < nan(), nan() >= nan(), nan() != nan())
print(2 == 2.0)
print(1 + 1 == 2 && 2 * 2 == 4)
let items = [1, 2, 3]
print(items.count == 3, items.count > 3, items.isEmpty == false)
