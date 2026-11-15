import SwiftUI

let email = "user@example.com"
print(email.contains("@"), email.contains("xyz"), "abc".contains(""), "".contains(""), "cafe\u{301}".contains("e"))
print("abc".contains("bc"), "café".contains("é"), "e\u{301}x".contains("é"))
let notes = ["Groceries", "Gym plan", "Ideas"]
print(notes.filter { $0.localizedCaseInsensitiveContains("g") })
print("Hello World".localizedCaseInsensitiveContains("WORLD"), "Straße".localizedCaseInsensitiveContains("STRASSE"), "abc".localizedCaseInsensitiveContains(""))
print("File10.txt".localizedStandardContains("file1"), "résumé".localizedStandardContains("resume"))
print("settings".capitalized, "hello world".capitalized, "o'neil mcDONALD 3rd".capitalized, "".capitalized.isEmpty)
print("  hi  ".trimmingCharacters(in: .whitespaces) + "|", "\n x \n".trimmingCharacters(in: .whitespacesAndNewlines) + "|")
print("\n\t y\n".trimmingCharacters(in: .whitespaces) + "|", "\n z\n".trimmingCharacters(in: .newlines) + "|")
print("a-b-c".replacingOccurrences(of: "-", with: "+"), "aaa".replacingOccurrences(of: "a", with: "bb"), "abc".replacingOccurrences(of: "", with: "x"))
print("a,b,,c".components(separatedBy: ","), "abc".components(separatedBy: ""), "".components(separatedBy: ","))
print("x--y".components(separatedBy: "--"), "e\u{301}".components(separatedBy: "e"))
let draft = "  hello  "
let trimmed = draft.trimmingCharacters(in: .whitespaces)
print(trimmed.isEmpty ? "empty" : trimmed)
print("one two".split(separator: " ").map(String.init), String("abc".prefix(2)).capitalized)
