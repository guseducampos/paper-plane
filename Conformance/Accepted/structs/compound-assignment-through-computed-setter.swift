struct Meter {
    var stored = 1

    mutating func reset() -> Int {
        stored = 100
        return 5
    }
    var total: Int {
        get {
            print("get")
            return stored
        }
        set {
            print("set \(newValue)")
            stored = newValue
        }
    }
}

func step() -> Int {
    print("step")
    return 2
}

var meter = Meter()
meter.total += step()
print(meter.stored)
meter.total *= step() + step()
print(meter.stored)

meter.total += meter.reset()
print(meter.stored)
meter.stored -= meter.reset()
print(meter.stored)
