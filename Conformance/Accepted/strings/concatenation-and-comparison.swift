let first = "Hello"
let second = "World"
let joined = first + ", " + second + "!"
print(joined)
var building = ""
building += "a"
building += "b" + "c"
building = building + building
print(building)
print(first + "" == first, "" + "" == "")
print("abc" == "abc", "abc" == "ABC", "abc" != "abd")
print("apple" < "apples", "apples" < "apple", "Zebra" < "apple", "apple" < "Zebra")
print("a" < "b", "b" < "a", "a" <= "a", "a" >= "b")
print("123" < "45", "123" < "124", "" < " ")
print("🙂" > "z", "é" > "z", "e" < "é")
let repeated = "ab" + "ab" + "ab"
print(repeated.count, repeated)
let pieces = ["x", "y", "z"]
var assembled = ""
for piece in pieces {
    assembled += piece + "-"
}
print(assembled)
print("tab\t" + "end")
print(first + " " + String(5) + " " + String(2.5))
