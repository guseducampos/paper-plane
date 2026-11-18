var fallback = 0

func bump(_ value: inout Int = fallback) {
    value += 1
}

bump()
print(fallback)
