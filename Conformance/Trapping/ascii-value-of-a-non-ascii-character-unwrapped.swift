var total = 0
for character in "abé" {
    print(character)
    total += Int(character.asciiValue!)
}
print(total)
