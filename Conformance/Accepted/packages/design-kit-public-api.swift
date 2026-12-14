import DesignKit

print(dkGreeting(for: "Ana"))
print(DKSpacing.small, DKSpacing.medium)
let price = DKPrice(cents: 1250).adding(DKPrice(cents: 5))
print(price.formatted)
print(price == DKPrice(cents: 1255), price.cents)
print(DKTone.allCases.map(\.label))
let tone: DKTone = .alert
switch tone {
case .calm: print("calm")
case .alert: print("alert")
}
print(dkVersion)
print(dkDescribe(DKTheme(themeName: "Night")))
let themed: any DKThemed = DKTheme(themeName: "Day")
print(themed.themeName)
