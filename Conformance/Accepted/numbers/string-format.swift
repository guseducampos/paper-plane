import SwiftUI

let seconds = 125
print(String(format: "%02d:%02d", seconds / 60, seconds % 60))
print(String(format: "%.1f", 3.14159), String(format: "%5.1f|", 2.0), String(format: "%-6.2f|", 1.5))
print(String(format: "%@ is %d%%", "rate", 50), String(format: "%%"))
print(String(format: "#%02X%02X%02X", 255, 128, 0), String(format: "%x %o %i", 255, 8, -3))
print(String(format: "%d", 5_000_000_000), String(format: "%ld", 5_000_000_000), String(format: "%lld", Int.min))
print(String(format: "%e %g %g", 12345.678, 0.0001, 1e20), String(format: "%+d %+.1f", 5, 2.5))
print(String(format: "%.2f", Double.nan), String(format: "%f", -Double.infinity), String(format: "%010.3f", -3.5))
print(String(format: "no conversions"), String(format: "%@ and %@", "é", "日本"))
let red = 0.5
print(String(format: "#%02X", Int(red * 255)))
