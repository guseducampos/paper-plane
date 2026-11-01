var total = 0
for i in 1...200 {
    total += i
    print("line", i, total)
}
let divisor = total - 20100
print("about to divide", divisor)
print(total / divisor)
print("unreachable")
