import SwiftUI

func show(_ date: Date) {
    print(date.timeIntervalSince1970 > 0)
}

show(.now.addingTimeInterval(60))
