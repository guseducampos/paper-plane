let text = "swiftui"
print(text.hasPrefix("swift"), text.hasPrefix("Swift"), text.hasPrefix("ui"))
print(text.hasSuffix("ui"), text.hasSuffix("UI"), text.hasSuffix("swift"))
print(text.hasPrefix(""), text.hasSuffix(""))
print(text.hasPrefix("swiftui"), text.hasSuffix("swiftui"))
print(text.hasPrefix("swiftuiX"), text.hasSuffix("Xswiftui"))
print("".hasPrefix(""), "".hasPrefix("a"), "".hasSuffix("a"))
print("a b".hasPrefix("a "), "a b".hasSuffix(" b"))
print(text.uppercased().hasPrefix("SWIFT"), text.lowercased().hasSuffix("ui"))
let paths = ["/usr/bin", "/usr/lib", "/etc", "usr/bin", ""]
var absolute = 0
var underUsr = 0
for path in paths {
    if path.hasPrefix("/") {
        absolute += 1
    }
    if path.hasPrefix("/usr/") {
        underUsr += 1
    }
}
print(absolute, underUsr)
print("file.swift".hasSuffix(".swift"), "file.swift.bak".hasSuffix(".swift"))
