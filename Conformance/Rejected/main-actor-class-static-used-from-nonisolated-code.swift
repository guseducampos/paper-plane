final class Plain { var count = 0 }
@MainActor final class Store { static let plain = Plain() }
func bump() { Store.plain.count += 1 }
bump()
print(Store.plain.count)
