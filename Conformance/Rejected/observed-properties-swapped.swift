final class Holder {
    var first = 1
    var other = 5 {
        didSet { print("other sees first", first) }
    }
}

let holder = Holder()
swap(&holder.first, &holder.other)
print(holder.first, holder.other)
