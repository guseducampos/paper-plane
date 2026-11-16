import SwiftUI

print(Date(timeIntervalSince1970: 0).formatted(.dateTime.hour(.twoDigits(amPM: .omitted))))
