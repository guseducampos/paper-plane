enum Reading: Comparable {
    case low(Int)
    case high(Int, String)
}
print(Reading.low(3) < .high(1, "a"))
