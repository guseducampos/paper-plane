var values = [10, 20, 30, 40]
print(values[0], values[3], values[values.count - 1])
values[0] = 11
values[values.count - 1] = 44
print(values)
values[1] += 5
values[2] *= 2
values[3] -= 4
print(values)
var i = 0
while i < values.count {
    values[i] = values[i] + i
    i += 1
}
print(values)
let index = 2
values[index] = values[index - 1] + values[index + 1]
print(values)
values[values[0] - 11] = 99
print(values)
var words = ["a", "b"]
words[0] = words[0] + words[1]
words[1] += "!"
print(words)
var flags = [false, false]
flags[1] = !flags[0]
print(flags)
var doubles = [1.5, 2.5]
doubles[0] = doubles[0] * doubles[1]
print(doubles)
var swapped = [1, 2, 3]
let held = swapped[0]
swapped[0] = swapped[2]
swapped[2] = held
print(swapped)
