func low() -> Int {
    print("low")
    return 5
}
func high() -> Int {
    print("high")
    return 9
}
switch 3 {
case low()...high():
    print("inside")
default:
    print("outside")
}
switch 7 {
case low()..<high():
    print("inside")
default:
    print("outside")
}
