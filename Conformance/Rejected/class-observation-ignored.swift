import SwiftUI

@Observable
final class Store {
    @ObservationIgnored var cache = 0
}

print(Store().cache)
