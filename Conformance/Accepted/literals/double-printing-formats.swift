let values: [Double] = [
    0.1 + 0.2,
    1e21,
    1e20,
    1e16,
    1e15,
    123456789.0,
    0.0001,
    0.00001,
    1.0 / 3.0,
    2.0 / 3.0,
    100.0 * 1.1,
    5e-324,
    1.7976931348623157e308,
    123456.789e3,
    0.1 * 3.0
]
for value in values {
    print(value)
}
print(values)
print("\(0.1 + 0.2)")
print(String(1e21))
print(String(0.1 + 0.2))
