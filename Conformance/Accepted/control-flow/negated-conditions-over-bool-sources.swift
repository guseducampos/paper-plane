import SwiftUI

struct Flags: Decodable {
    let on: Bool
    let off: Bool
    let maybe: Bool?
}

let flags = try! JSONDecoder().decode(Flags.self, from: Data("{\"on\": true, \"off\": false, \"maybe\": true}".utf8))
let words = ["alpha", "beta", ""]
var notes: [String] = []
if !flags.on { notes.append("on was false") } else { notes.append("on was true") }
if !flags.off { notes.append("off was false") }
if !(flags.maybe ?? false) { notes.append("maybe was not true") } else { notes.append("maybe was true") }
if !words.contains("beta") { notes.append("no beta") } else { notes.append("beta") }
if !words[2].isEmpty { notes.append("third not empty") } else { notes.append("third empty") }
if !"beta".hasPrefix("be") { notes.append("no prefix") } else { notes.append("prefix") }
if !(words[0] < words[1]) { notes.append("not ordered") } else { notes.append("ordered") }
if !words.isEmpty { notes.append("words") }
var countdown = 3
while !(countdown == 0) {
    countdown -= 1
}
func check(_ flag: Bool) -> String {
    guard !flag else { return "flag set" }
    return "flag clear"
}
notes.append(check(flags.on))
notes.append(check(flags.off))
print(notes.joined(separator: ", "), countdown)
