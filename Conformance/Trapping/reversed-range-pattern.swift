let low = 5
print("before")
switch 3 {
case low...1:
    print("inside")
default:
    print("outside")
}
print("after")
