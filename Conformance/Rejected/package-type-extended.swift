import DesignKit

extension DKPrice {
    var doubled: Int { cents * 2 }
}

print(DKPrice(cents: 2).doubled)
