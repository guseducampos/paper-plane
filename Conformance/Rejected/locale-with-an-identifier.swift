import SwiftUI

let locale = Locale(identifier: "en_US")
print(Date(timeIntervalSince1970: 0).formatted(.dateTime.locale(locale)))
