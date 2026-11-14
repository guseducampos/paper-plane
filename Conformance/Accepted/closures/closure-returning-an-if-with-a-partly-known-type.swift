let values = [1, 2, 3].compactMap { value in
    return if value > 1 { value } else { nil }
}
print(values)
let total = [1, 2, 3].reduce(0) { sum, value in
    return if value > 1 { sum + value } else { sum }
}
print(total)
