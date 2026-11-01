var i = 0
while i < 3 {
    print("while", i)
    i += 1
}
var j = 10
while j < 3 {
    print("never")
    j += 1
}
var k = 10
repeat {
    print("repeat runs once", k)
    k += 1
} while k < 3
var n = 27
var steps = 0
while n != 1 {
    if n % 2 == 0 {
        n /= 2
    } else {
        n = 3 * n + 1
    }
    steps += 1
}
print("collatz steps", steps)
var total = 0
var counter = 1
repeat {
    total += counter
    counter += 1
} while counter <= 100
print(total)
var countdown = 5
while countdown > 0 {
    countdown -= 1
    if countdown == 2 {
        break
    }
}
print(countdown)
