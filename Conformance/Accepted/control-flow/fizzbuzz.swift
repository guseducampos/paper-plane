for number in 1...20 {
    if number % 15 == 0 {
        print("FizzBuzz")
    } else if number % 5 == 0 {
        print("Buzz")
    } else if number % 3 == 0 {
        print("Fizz")
    } else {
        print(number)
    }
}
