import Foundation

public struct MetalShaderValidationError: Error, Sendable, Equatable {
    public let item: String
    public let alternative: String?

    public init(item: String, alternative: String? = nil) {
        self.item = item
        self.alternative = alternative
    }
}

public enum MetalShaderValidator {
    private static let forbiddenKeywords: Set<String> = [
        "while", "do", "goto", "asm", "__asm", "__asm__", "volatile",
        "device", "constant", "thread", "threadgroup", "threadgroup_imageblock", "object_data",
        "raytracing", "kernel", "vertex", "fragment", "mesh", "object",
        "namespace", "using", "class", "union", "typedef", "template",
        "operator", "sizeof", "alignof", "reinterpret_cast", "const_cast", "static_cast",
        "extern", "static", "thread_local", "register",
        "texture1d", "texture2d", "texture3d", "texturecube", "depth2d",
        "sampler", "buffer", "atomic", "atomic_int", "atomic_uint", "atomic_float",
        "simdgroup", "quad_shuffle", "simd_shuffle", "discard_fragment",
    ]

    public static func validate(_ source: String) -> Result<String, MetalShaderValidationError> {
        let trimmed = source.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return .failure(MetalShaderValidationError(
                item: "empty Metal shader fragment",
                alternative: "return a float4 color using uv, size, time, touch, or p0...p7"
            ))
        }
        guard source.utf8.count <= maximumMetalShaderSourceBytes else {
            return .failure(MetalShaderValidationError(
                item: "Metal shader fragment exceeds \(maximumMetalShaderSourceBytes) bytes",
                alternative: "keep the shader fragment compact"
            ))
        }

        let stripped: String
        switch stripComments(source) {
        case .success(let text): stripped = text
        case .failure(let error): return .failure(error)
        }

        if stripped.contains("#") {
            return .failure(MetalShaderValidationError(
                item: "preprocessor directive '#' in Metal shader",
                alternative: "write pure MSL statements without #include or #define"
            ))
        }
        if stripped.contains("->") {
            return .failure(MetalShaderValidationError(
                item: "pointer dereference '->' in Metal shader",
                alternative: "use value types such as float2, float3, and float4"
            ))
        }
        if stripped.contains("::") {
            return .failure(MetalShaderValidationError(
                item: "scope operator '::' in Metal shader",
                alternative: "call Metal math functions directly without namespaces"
            ))
        }
        if hasSingleAmpersand(stripped) {
            return .failure(MetalShaderValidationError(
                item: "address-of or bitwise '&' in Metal shader",
                alternative: "use '&&' for logical AND and value arithmetic"
            ))
        }
        if stripped.contains("[[") || stripped.contains("]]") {
            return .failure(MetalShaderValidationError(
                item: "attribute '[[...]]' in Metal shader",
                alternative: "write only the fragment body; uniforms and stage attributes are provided automatically"
            ))
        }

        let tokens = tokenizeIdentifiers(stripped)
        if !tokens.contains("return") {
            return .failure(MetalShaderValidationError(
                item: "Metal shader fragment missing 'return'",
                alternative: "end the fragment body with 'return float4(r, g, b, 1.0);'"
            ))
        }
        for token in tokens {
            if forbiddenKeywords.contains(token) {
                return .failure(MetalShaderValidationError(
                    item: "unsupported Metal keyword '\(token)'",
                    alternative: "use bounded 'for (int i = 0; i < N; i++)' loops and pure float/vector math"
                ))
            }
            if token.hasPrefix("dui_") || token.hasPrefix("__") {
                return .failure(MetalShaderValidationError(
                    item: "reserved identifier '\(token)' in Metal shader",
                    alternative: "use ordinary local variable names"
                ))
            }
        }

        if let loopError = validateLoops(in: stripped) {
            return .failure(loopError)
        }

        return .success(stripped)
    }

    private static func stripComments(_ source: String) -> Result<String, MetalShaderValidationError> {
        let chars = Array(source)
        var out = ""
        out.reserveCapacity(chars.count)
        var i = 0
        while i < chars.count {
            if chars[i] == "\"" || chars[i] == "'" {
                return .failure(MetalShaderValidationError(
                    item: "string or character literal in Metal shader",
                    alternative: "use numeric and vector literals in MSL"
                ))
            }
            if i + 1 < chars.count && chars[i] == "/" && chars[i + 1] == "/" {
                i += 2
                while i < chars.count && chars[i] != "\n" {
                    i += 1
                }
                continue
            }
            if i + 1 < chars.count && chars[i] == "/" && chars[i + 1] == "*" {
                i += 2
                var closed = false
                while i + 1 < chars.count {
                    if chars[i] == "*" && chars[i + 1] == "/" {
                        i += 2
                        closed = true
                        break
                    }
                    i += 1
                }
                if !closed {
                    return .failure(MetalShaderValidationError(
                        item: "unterminated block comment in Metal shader"
                    ))
                }
                out.append(" ")
                continue
            }
            out.append(chars[i])
            i += 1
        }
        return .success(out)
    }

    private static func hasSingleAmpersand(_ text: String) -> Bool {
        let chars = Array(text)
        var i = 0
        while i < chars.count {
            if chars[i] == "&" {
                if i + 1 < chars.count && chars[i + 1] == "&" {
                    i += 2
                    continue
                }
                return true
            }
            i += 1
        }
        return false
    }

    private static func tokenizeIdentifiers(_ text: String) -> [String] {
        var result: [String] = []
        var current = ""
        for ch in text {
            if ch.isLetter || ch.isNumber || ch == "_" {
                current.append(ch)
            } else {
                if !current.isEmpty {
                    if let first = current.first, first.isLetter || first == "_" {
                        result.append(current)
                    }
                    current = ""
                }
            }
        }
        if !current.isEmpty, let first = current.first, first.isLetter || first == "_" {
            result.append(current)
        }
        return result
    }

    private static func validateLoops(in text: String) -> MetalShaderValidationError? {
        let chars = Array(text)
        var braceDepth = 0
        var activeLoopStack: [(braceDepth: Int, iterations: Int)] = []
        var pendingLoopIterations: Int? = nil
        var i = 0

        while i < chars.count {
            let ch = chars[i]
            if ch == "{" {
                braceDepth += 1
                if let count = pendingLoopIterations {
                    activeLoopStack.append((braceDepth: braceDepth, iterations: count))
                    pendingLoopIterations = nil
                    if activeLoopStack.count > maximumMetalShaderLoopNesting {
                        return MetalShaderValidationError(
                            item: "nested Metal shader loops deeper than \(maximumMetalShaderLoopNesting)",
                            alternative: "keep loop nesting to at most \(maximumMetalShaderLoopNesting) levels"
                        )
                    }
                    let product = activeLoopStack.reduce(1) { $0 * $1.iterations }
                    if product > maximumMetalShaderLoopProduct {
                        return MetalShaderValidationError(
                            item: "nested Metal shader loops exceed \(maximumMetalShaderLoopProduct) total iterations per pixel",
                            alternative: "reduce the loop bounds so their product is at most \(maximumMetalShaderLoopProduct)"
                        )
                    }
                }
                i += 1
                continue
            }
            if ch == "}" {
                while let top = activeLoopStack.last, top.braceDepth == braceDepth {
                    activeLoopStack.removeLast()
                }
                braceDepth = max(0, braceDepth - 1)
                i += 1
                continue
            }

            if ch == "f" && i + 2 < chars.count && chars[i + 1] == "o" && chars[i + 2] == "r" {
                let prevIsIdent = i > 0 && (chars[i - 1].isLetter || chars[i - 1].isNumber || chars[i - 1] == "_")
                let nextIsIdent = i + 3 < chars.count && (chars[i + 3].isLetter || chars[i + 3].isNumber || chars[i + 3] == "_")
                if !prevIsIdent && !nextIsIdent {
                    var j = i + 3
                    while j < chars.count && chars[j].isWhitespace { j += 1 }
                    guard j < chars.count && chars[j] == "(" else {
                        return MetalShaderValidationError(item: "malformed 'for' loop in Metal shader")
                    }
                    var depth = 0
                    let headerStart = j + 1
                    var headerEnd = -1
                    while j < chars.count {
                        if chars[j] == "(" { depth += 1 }
                        else if chars[j] == ")" {
                            depth -= 1
                            if depth == 0 {
                                headerEnd = j
                                break
                            }
                        }
                        j += 1
                    }
                    guard headerEnd > headerStart else {
                        return MetalShaderValidationError(item: "unterminated 'for' header in Metal shader")
                    }
                    let header = String(chars[headerStart..<headerEnd])
                    switch parseBoundedForHeader(header) {
                    case .success(let iterations):
                        var k = headerEnd + 1
                        while k < chars.count && chars[k].isWhitespace { k += 1 }
                        guard k < chars.count && chars[k] == "{" else {
                            return MetalShaderValidationError(
                                item: "'for' loop without braces in Metal shader",
                                alternative: "wrap every 'for' loop body in { ... }"
                            )
                        }
                        pendingLoopIterations = iterations
                        i = k
                        continue
                    case .failure(let error):
                        return error
                    }
                }
            }
            i += 1
        }
        return nil
    }

    private static func parseBoundedForHeader(_ header: String) -> Result<Int, MetalShaderValidationError> {
        let parts = header.split(separator: ";", omittingEmptySubsequences: false).map {
            $0.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        guard parts.count == 3 else {
            return .failure(MetalShaderValidationError(
                item: "unsupported 'for' loop '\(header)' in Metal shader",
                alternative: "use 'for (int i = 0; i < N; i++)' with a constant N <= \(maximumMetalShaderLoopIterations)"
            ))
        }

        let initPart = parts[0]
        let condPart = parts[1]
        let stepPart = parts[2]

        guard let (loopVar, startValue) = parseForInit(initPart) else {
            return .failure(MetalShaderValidationError(
                item: "unbounded 'for' initializer '\(initPart)' in Metal shader",
                alternative: "write 'int i = 0' with a non-negative integer literal"
            ))
        }

        guard let (condVar, inclusive, endValue) = parseForCondition(condPart), condVar == loopVar else {
            return .failure(MetalShaderValidationError(
                item: "unbounded 'for' condition '\(condPart)' in Metal shader",
                alternative: "write '\(loopVar) < N' with an integer literal N <= \(maximumMetalShaderLoopIterations)"
            ))
        }

        guard let stepValue = parseForStep(stepPart, loopVar: loopVar) else {
            return .failure(MetalShaderValidationError(
                item: "unsupported 'for' increment '\(stepPart)' in Metal shader",
                alternative: "use '\(loopVar)++' or '\(loopVar) += k' with a positive literal"
            ))
        }

        let span = inclusive ? (endValue - startValue + 1) : (endValue - startValue)
        if span <= 0 {
            return .success(1)
        }
        let iterations = (span + stepValue - 1) / stepValue
        guard iterations <= maximumMetalShaderLoopIterations else {
            return .failure(MetalShaderValidationError(
                item: "Metal shader loop runs \(iterations) iterations (limit \(maximumMetalShaderLoopIterations))",
                alternative: "reduce the loop bound to at most \(maximumMetalShaderLoopIterations)"
            ))
        }
        return .success(iterations)
    }

    private static func isIdentifier(_ text: String) -> Bool {
        guard let first = text.first, first.isLetter || first == "_" else { return false }
        return text.allSatisfy { $0.isLetter || $0.isNumber || $0 == "_" }
    }

    private static func parseForInit(_ text: String) -> (String, Int)? {
        let eqParts = text.split(separator: "=", maxSplits: 2, omittingEmptySubsequences: false)
        guard eqParts.count == 2 else { return nil }
        let lhsTokens = eqParts[0].split(whereSeparator: \.isWhitespace).map(String.init)
        guard lhsTokens.count == 2, lhsTokens[0] == "int", isIdentifier(lhsTokens[1]) else { return nil }
        let rhs = eqParts[1].trimmingCharacters(in: .whitespacesAndNewlines)
        guard !rhs.isEmpty, rhs.allSatisfy(\.isNumber), let value = Int(rhs) else { return nil }
        return (lhsTokens[1], value)
    }

    private static func parseForCondition(_ text: String) -> (String, Bool, Int)? {
        let inclusive: Bool
        let op: String
        if text.contains("<=") {
            inclusive = true
            op = "<="
        } else if text.contains("<") {
            inclusive = false
            op = "<"
        } else {
            return nil
        }
        guard let range = text.range(of: op) else { return nil }
        let lhs = text[..<range.lowerBound].trimmingCharacters(in: .whitespacesAndNewlines)
        let rhs = text[range.upperBound...].trimmingCharacters(in: .whitespacesAndNewlines)
        guard isIdentifier(lhs), !rhs.isEmpty, rhs.allSatisfy(\.isNumber), let bound = Int(rhs) else { return nil }
        return (lhs, inclusive, bound)
    }

    private static func parseForStep(_ text: String, loopVar: String) -> Int? {
        let compact = text.filter { !$0.isWhitespace }
        if compact == "\(loopVar)++" || compact == "++\(loopVar)" {
            return 1
        }
        let prefix = "\(loopVar)+="
        if compact.hasPrefix(prefix) {
            let suffix = String(compact.dropFirst(prefix.count))
            if !suffix.isEmpty, suffix.allSatisfy(\.isNumber), let step = Int(suffix), step > 0 {
                return step
            }
        }
        return nil
    }
}
