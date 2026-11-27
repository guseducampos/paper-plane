import SwiftUI

let dates = [
    Date(timeIntervalSince1970: Double.nan),
    Date(timeIntervalSince1970: Double.infinity),
    Date(timeIntervalSince1970: -Double.infinity),
    Date(timeIntervalSince1970: 1e300),
    Date(timeIntervalSince1970: -1e18),
]

func attempt(_ label: String, _ encoder: JSONEncoder, _ date: Date) {
    do {
        let data = try encoder.encode([date])
        print(label, String(decoding: data, as: UTF8.self))
    } catch EncodingError.invalidValue {
        print(label, "invalidValue")
    } catch {
        print(label, "other")
    }
}

for (index, date) in dates.enumerated() {
    let deferred = JSONEncoder()
    attempt("deferred \(index)", deferred, date)
    let seconds = JSONEncoder()
    seconds.dateEncodingStrategy = .secondsSince1970
    attempt("seconds \(index)", seconds, date)
    let milliseconds = JSONEncoder()
    milliseconds.dateEncodingStrategy = .millisecondsSince1970
    attempt("milliseconds \(index)", milliseconds, date)
    let iso = JSONEncoder()
    iso.dateEncodingStrategy = .iso8601
    attempt("iso \(index)", iso, date)
}
