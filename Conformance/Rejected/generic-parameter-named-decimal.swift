import SwiftUI
func first<Decimal>(_ items: [Decimal]) -> Decimal? {
    items.first
}
print(first([1, 2]) ?? 0)
