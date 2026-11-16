func make() -> Int {
    final class Local {
        var value = 1
    }
    return Local().value
}

print(make())
