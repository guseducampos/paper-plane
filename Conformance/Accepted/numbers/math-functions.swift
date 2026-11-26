import SwiftUI

let samples: [Double] = [0.0, -0.0, 0.5, -0.5, 1.0, 2.5, -2.5, 10.0, 1e300, -1e300, Double.infinity, -Double.infinity, Double.nan]
for value in samples {
    print("round", round(value), trunc(value), fabs(value), abs(value))
    print("trig", tan(value), atan(value), sinh(value), cosh(value), tanh(value))
    print("exp", exp(value), exp2(value), cbrt(value))
    print("log", log(value), log2(value), log10(value))
}
print(asin(0.5), acos(0.5), asin(2.0), acos(-2.0), asin(-1.0), acos(1.0), asin(Double.nan))
print(tan(Double.pi / 4), tan(Double.pi / 2), tan(1e22), atan(1.0) * 4)
print(atan2(1.0, 1.0), atan2(-1.0, -1.0), atan2(0.0, -1.0), atan2(-0.0, -1.0), atan2(0.0, 0.0), atan2(1.0, 0.0), atan2(Double.infinity, Double.infinity))
print(log(-1.0), log(0.0), log2(8.0), log10(1000.0), log(Double.pi), log2(-0.0), log10(-1.0))
print(exp(1.0), exp(710.0), exp(-750.0), exp2(10.0), exp2(1024.0), exp2(-1080.0), exp2(0.5))
print(fmod(7.5, 2.0), fmod(-7.5, 2.0), fmod(7.5, -2.0), fmod(1.0, 0.0), fmod(Double.infinity, 2.0), fmod(2.0, Double.infinity), fmod(-0.0, 3.0))
print(hypot(3.0, 4.0), hypot(1e200, 1e200), hypot(Double.infinity, Double.nan), hypot(-3.0, 0.0), hypot(0.0, 0.0))
print(cbrt(27.0), cbrt(-8.0), cbrt(2.0), cbrt(-0.0), cbrt(1e-300))
print(round(2.5), round(-2.5), round(0.49999999999999994), round(-0.4), round(3), trunc(2.9), trunc(-2.9), trunc(-0.5))
print(sinh(1.0), cosh(1.0), tanh(1.0), sinh(710.0), cosh(-710.0), tanh(20.0), tanh(-0.0))
print(tan(1.0), exp(2.5), log(3.0), round(4), hypot(3, 4.0), fmod(9, 4), atan2(1.0, 2), sin(-1.0), exp(1.0 + 1))
let width: CGFloat = 2.5
print(round(width), exp(CGFloat(0)), hypot(width, 1))
let computed = [1.0, 2.0, 3.0].map { log($0) + exp($0) }
print(computed)
func hypotenuse(_ a: Double, _ b: Double) -> Double { sqrt(a * a + b * b) }
print(hypotenuse(3, 4), cbrt(hypotenuse(3, 4) * 5.0))
print(trunc(-1), fabs(-1), trunc(7), fabs(3))
print(round(Double.pi), sqrt(Double.pi), floor(Double.pi), ceil(Double.pi), fabs(Double.pi), trunc(Double.pi), fmod(Double.pi, 2), pow(Double.pi, 2.0))
let fromContext: Double = sin(1.0) + cos(Double.pi)
print(fromContext)
