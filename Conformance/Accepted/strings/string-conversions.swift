print(String(0), String(42), String(-42))
print(String(1.0), String(2.5), String(-0.25))
print(String(1e21), String(0.1 + 0.2), String(100.0))
let number = 12
let label = "n=" + String(number)
print(label)
print(String(number * number) + "!")
print(String(Double(number) / 5))
print(String(number / 5))
print(String(-number % 5))
print(String(Int(2.9)))
print(String(Double(7)))
print(String(String(5)))
print(String(5).count, String(-5).count, String(12345).count)
print(String(1.5).count, String(100.0).count)
var digits = ""
for i in 0..<10 {
    digits += String(i)
}
print(digits)
print("a" + String(1) + String(2.0))
