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
    private enum Token: Equatable {
        case identifier(String)
        case number(String)
        case symbol(String)
    }

    private struct ActiveLoop {
        let braceDepth: Int
        let iterations: Int
        let variable: String
    }

    private static let maximumLoopLiteralValue = 10_000

    private static let mutationOperators: Set<String> = [
        "=", "+=", "-=", "*=", "/=", "%=", "<<=", ">>=", "&=", "|=", "^=", "++", "--",
    ]

    private static let forbiddenKeywords: Set<String> = [
        "while", "do", "goto", "asm", "__asm", "__asm__", "volatile",
        "device", "constant", "thread", "threadgroup", "threadgroup_imageblock", "object_data",
        "raytracing", "kernel", "vertex", "fragment", "mesh", "object",
        "namespace", "using", "class", "struct", "enum", "union", "typedef", "template",
        "auto", "decltype", "constexpr", "consteval", "constinit", "nullptr", "NULL",
        "uintptr_t", "intptr_t", "ptrdiff_t", "size_t",
        "operator", "sizeof", "alignof", "alignas", "typeid", "noexcept",
        "reinterpret_cast", "const_cast", "static_cast", "dynamic_cast",
        "extern", "static", "thread_local", "register", "mutable", "inline", "noinline",
        "friend", "virtual", "explicit", "export", "this", "new", "delete",
        "try", "catch", "throw", "co_await", "co_return", "co_yield", "concept", "requires",
        "bitand", "bitor", "xor", "compl", "and", "or", "not", "and_eq", "or_eq", "xor_eq", "not_eq",
        "texture1d", "texture1d_array", "texture2d", "texture2d_array", "texture2d_ms", "texture2d_ms_array",
        "texture3d", "texturecube", "texturecube_array", "texture_buffer",
        "depth2d", "depth2d_array", "depth2d_ms", "depth2d_ms_array", "depthcube", "depthcube_array",
        "sampler", "buffer", "imageblock", "visible_function_table", "intersection_function_table",
        "indirect_command_buffer", "ray_data", "mem_flags",
        "atomic", "atomic_bool", "atomic_int", "atomic_uint", "atomic_ulong", "atomic_float",
        "simdgroup", "simdgroup_barrier", "threadgroup_barrier",
        "simd_shuffle", "simd_shuffle_down", "simd_shuffle_up", "simd_shuffle_xor",
        "simd_broadcast", "simd_broadcast_first", "simd_ballot",
        "quad_shuffle", "quad_shuffle_down", "quad_shuffle_up", "quad_shuffle_xor",
        "quad_shuffle_rotate_down", "quad_shuffle_rotate_up", "quad_broadcast",
        "discard_fragment", "frexp", "remquo",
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
        if source.unicodeScalars.contains("\\") {
            return .failure(MetalShaderValidationError(
                item: "backslash '\\' in Metal shader",
                alternative: "write ordinary multi-line MSL statements without line splicing"
            ))
        }

        let stripped: String
        switch stripComments(source) {
        case .success(let text): stripped = text
        case .failure(let error): return .failure(error)
        }

        let tokens: [Token]
        switch tokenize(stripped) {
        case .success(let list): tokens = list
        case .failure(let error): return .failure(error)
        }

        var hasReturn = false
        for token in tokens {
            if case .identifier(let name) = token {
                if name == "return" {
                    hasReturn = true
                }
                if forbiddenKeywords.contains(name) {
                    return .failure(MetalShaderValidationError(
                        item: "unsupported Metal keyword '\(name)'",
                        alternative: "use bounded 'for (int i = 0; i < N; i++)' loops and pure float/vector math"
                    ))
                }
                if name.hasPrefix("paperplane_") || name.hasPrefix("__") {
                    return .failure(MetalShaderValidationError(
                        item: "reserved identifier '\(name)' in Metal shader",
                        alternative: "use ordinary local variable names"
                    ))
                }
            }
        }
        if !hasReturn {
            return .failure(MetalShaderValidationError(
                item: "Metal shader fragment missing 'return'",
                alternative: "end the fragment body with 'return float4(r, g, b, 1.0);'"
            ))
        }

        if let structureError = validateStructureAndLoops(tokens) {
            return .failure(structureError)
        }

        return .success(stripped)
    }

    private static func stripComments(_ source: String) -> Result<String, MetalShaderValidationError> {
        let scalars = Array(source.unicodeScalars)
        var out = ""
        out.reserveCapacity(scalars.count)
        var i = 0
        while i < scalars.count {
            let s = scalars[i]
            if s == "\"" || s == "'" {
                return .failure(MetalShaderValidationError(
                    item: "string or character literal in Metal shader",
                    alternative: "use numeric and vector literals in MSL"
                ))
            }
            if i + 1 < scalars.count && s == "/" && scalars[i + 1] == "/" {
                i += 2
                while i < scalars.count && scalars[i] != "\n" && scalars[i] != "\r" {
                    i += 1
                }
                continue
            }
            if i + 1 < scalars.count && s == "/" && scalars[i + 1] == "*" {
                i += 2
                var closed = false
                while i + 1 < scalars.count {
                    if scalars[i] == "*" && scalars[i + 1] == "/" {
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
            guard s.isASCII else {
                return .failure(MetalShaderValidationError(
                    item: "non-ASCII character in Metal shader",
                    alternative: "use ASCII characters in MSL code"
                ))
            }
            out.unicodeScalars.append(s)
            i += 1
        }
        return .success(out)
    }

    private static func tokenize(_ text: String) -> Result<[Token], MetalShaderValidationError> {
        let bytes = Array(text.utf8)
        var tokens: [Token] = []
        var i = 0

        func isIdentStart(_ b: UInt8) -> Bool {
            (b >= 65 && b <= 90) || (b >= 97 && b <= 122) || b == 95
        }
        func isDigit(_ b: UInt8) -> Bool {
            b >= 48 && b <= 57
        }
        func isIdentContinue(_ b: UInt8) -> Bool {
            isIdentStart(b) || isDigit(b)
        }
        func isSpace(_ b: UInt8) -> Bool {
            b == 32 || b == 9 || b == 10 || b == 13 || b == 11 || b == 12
        }

        while i < bytes.count {
            let b = bytes[i]
            if isSpace(b) {
                i += 1
                continue
            }
            if b == 35 {
                return .failure(MetalShaderValidationError(
                    item: "preprocessor directive '#' in Metal shader",
                    alternative: "write pure MSL statements without #include or #define"
                ))
            }
            if b == 91 || b == 93 {
                return .failure(MetalShaderValidationError(
                    item: "bracket syntax '[...]' in Metal shader",
                    alternative: "use float2, float3, float4 swizzles instead of arrays or attributes"
                ))
            }

            if isIdentStart(b) {
                let start = i
                i += 1
                while i < bytes.count && isIdentContinue(bytes[i]) {
                    i += 1
                }
                let word = String(decoding: bytes[start..<i], as: UTF8.self)
                tokens.append(.identifier(word))
                continue
            }

            if isDigit(b) {
                let start = i
                i += 1
                while i < bytes.count && (isIdentContinue(bytes[i]) || bytes[i] == 46) {
                    if (bytes[i] == 101 || bytes[i] == 69) && i + 1 < bytes.count && (bytes[i + 1] == 43 || bytes[i + 1] == 45) {
                        i += 2
                        continue
                    }
                    i += 1
                }
                let num = String(decoding: bytes[start..<i], as: UTF8.self)
                tokens.append(.number(num))
                continue
            }

            let next: UInt8 = i + 1 < bytes.count ? bytes[i + 1] : 0
            let next2: UInt8 = i + 2 < bytes.count ? bytes[i + 2] : 0

            if (b == 37 && next == 58) || (b == 60 && next == 37) || (b == 37 && next == 62)
                || (b == 60 && next == 58) || (b == 58 && next == 62) {
                return .failure(MetalShaderValidationError(
                    item: "C++ digraph token in Metal shader",
                    alternative: "use standard ASCII braces and operators"
                ))
            }
            if b == 45 && next == 62 {
                return .failure(MetalShaderValidationError(
                    item: "pointer dereference '->' in Metal shader",
                    alternative: "use value types such as float2, float3, and float4"
                ))
            }
            if b == 58 && next == 58 {
                return .failure(MetalShaderValidationError(
                    item: "scope operator '::' in Metal shader",
                    alternative: "call Metal math functions directly without namespaces"
                ))
            }
            if b == 38 {
                if next == 38 && next2 != 38 {
                    tokens.append(.symbol("&&"))
                    i += 2
                    continue
                }
                return .failure(MetalShaderValidationError(
                    item: "address-of or bitwise '&' in Metal shader",
                    alternative: "use '&&' for logical AND and value arithmetic"
                ))
            }

            if (b == 60 && next == 60 && next2 == 61) || (b == 62 && next == 62 && next2 == 61) {
                let sym = String(decoding: bytes[i..<(i + 3)], as: UTF8.self)
                tokens.append(.symbol(sym))
                i += 3
                continue
            }

            let two = (b, next)
            switch two {
            case (43, 43), (45, 45), (43, 61), (45, 61), (42, 61), (47, 61), (37, 61),
                 (61, 61), (33, 61), (60, 61), (62, 61), (124, 124), (124, 61), (94, 61),
                 (60, 60), (62, 62):
                let sym = String(decoding: bytes[i..<(i + 2)], as: UTF8.self)
                tokens.append(.symbol(sym))
                i += 2
                continue
            default:
                break
            }

            let sym = String(UnicodeScalar(b))
            tokens.append(.symbol(sym))
            i += 1
        }

        return .success(tokens)
    }

    private static func validateStructureAndLoops(_ tokens: [Token]) -> MetalShaderValidationError? {
        var braceDepth = 0
        var parenDepth = 0
        var activeLoopStack: [ActiveLoop] = []
        var pendingLoop: (iterations: Int, variable: String)? = nil
        var totalIterations = 0
        var i = 0

        while i < tokens.count {
            let token = tokens[i]

            if token == .symbol("{") {
                braceDepth += 1
                if let pending = pendingLoop {
                    pendingLoop = nil
                    if activeLoopStack.contains(where: { $0.variable == pending.variable }) {
                        return MetalShaderValidationError(
                            item: "nested 'for' loop shadows outer loop variable '\(pending.variable)'",
                            alternative: "use a distinct loop variable name such as 'j'"
                        )
                    }
                    activeLoopStack.append(ActiveLoop(
                        braceDepth: braceDepth,
                        iterations: pending.iterations,
                        variable: pending.variable
                    ))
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
                    totalIterations += product
                    if totalIterations > maximumMetalShaderTotalLoopIterations {
                        return MetalShaderValidationError(
                            item: "Metal shader loops exceed \(maximumMetalShaderTotalLoopIterations) cumulative iterations per pixel",
                            alternative: "reduce total loop work across the shader"
                        )
                    }
                }
                i += 1
                continue
            }

            if token == .symbol("}") {
                guard braceDepth > 0 else {
                    return MetalShaderValidationError(
                        item: "unmatched closing brace '}' in Metal shader",
                        alternative: "keep all statements balanced inside the fragment body"
                    )
                }
                while let top = activeLoopStack.last, top.braceDepth == braceDepth {
                    activeLoopStack.removeLast()
                }
                braceDepth -= 1
                i += 1
                continue
            }

            if token == .symbol("(") {
                parenDepth += 1
                i += 1
                continue
            }

            if token == .symbol(")") {
                guard parenDepth > 0 else {
                    return MetalShaderValidationError(
                        item: "unmatched closing parenthesis ')' in Metal shader"
                    )
                }
                if !activeLoopStack.isEmpty, i + 1 < tokens.count,
                   case .symbol(let nextOp) = tokens[i + 1], mutationOperators.contains(nextOp) {
                    return MetalShaderValidationError(
                        item: "parenthesized assignment inside Metal shader loop",
                        alternative: "assign directly to a local variable instead of a parenthesized expression"
                    )
                }
                parenDepth -= 1
                i += 1
                continue
            }

            if !activeLoopStack.isEmpty,
               (token == .symbol("++") || token == .symbol("--")),
               i + 1 < tokens.count, tokens[i + 1] == .symbol("(") {
                return MetalShaderValidationError(
                    item: "parenthesized increment or decrement inside Metal shader loop",
                    alternative: "modify a local variable directly without parentheses"
                )
            }

            if !activeLoopStack.isEmpty, case .identifier(let name) = token,
               activeLoopStack.contains(where: { $0.variable == name }) {
                let prev = i > 0 ? tokens[i - 1] : nil
                let next = i + 1 < tokens.count ? tokens[i + 1] : nil
                if prev == .symbol("++") || prev == .symbol("--") {
                    return MetalShaderValidationError(
                        item: "mutating loop variable '\(name)' inside loop body",
                        alternative: "treat the loop counter '\(name)' as read-only inside the loop"
                    )
                }
                if case .symbol(let op)? = next, mutationOperators.contains(op) {
                    return MetalShaderValidationError(
                        item: "mutating loop variable '\(name)' inside loop body",
                        alternative: "treat the loop counter '\(name)' as read-only inside the loop"
                    )
                }
                if case .identifier(let typeKeyword)? = prev,
                   typeKeyword == "int" || typeKeyword == "uint" || typeKeyword == "float" || typeKeyword == "half" || typeKeyword == "bool" {
                    return MetalShaderValidationError(
                        item: "shadowing loop variable '\(name)' inside loop body",
                        alternative: "use a different local variable name"
                    )
                }
            }

            if token == .identifier("for") {
                guard i + 1 < tokens.count, tokens[i + 1] == .symbol("(") else {
                    return MetalShaderValidationError(item: "malformed 'for' loop in Metal shader")
                }
                var depth = 0
                let headerStart = i + 2
                var headerEnd = -1
                var j = i + 1
                while j < tokens.count {
                    if tokens[j] == .symbol("(") {
                        depth += 1
                    } else if tokens[j] == .symbol(")") {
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
                let headerTokens = Array(tokens[headerStart..<headerEnd])
                switch parseBoundedForHeader(headerTokens) {
                case .success(let parsed):
                    guard headerEnd + 1 < tokens.count, tokens[headerEnd + 1] == .symbol("{") else {
                        return MetalShaderValidationError(
                            item: "'for' loop without braces in Metal shader",
                            alternative: "wrap every 'for' loop body in { ... }"
                        )
                    }
                    pendingLoop = parsed
                    i = headerEnd + 1
                    continue
                case .failure(let error):
                    return error
                }
            }

            i += 1
        }

        if braceDepth != 0 {
            return MetalShaderValidationError(
                item: "unclosed brace '{' in Metal shader",
                alternative: "close every opened '{' with a matching '}'"
            )
        }
        if parenDepth != 0 {
            return MetalShaderValidationError(
                item: "unclosed parenthesis '(' in Metal shader"
            )
        }
        return nil
    }

    private static func parseBoundedForHeader(_ tokens: [Token]) -> Result<(iterations: Int, variable: String), MetalShaderValidationError> {
        var sections: [[Token]] = [[]]
        for token in tokens {
            if token == .symbol(";") {
                sections.append([])
            } else {
                sections[sections.count - 1].append(token)
            }
        }
        guard sections.count == 3 else {
            return .failure(MetalShaderValidationError(
                item: "unsupported 'for' loop header in Metal shader",
                alternative: "use 'for (int i = 0; i < N; i++)' with a constant N <= \(maximumMetalShaderLoopIterations)"
            ))
        }

        let initSection = sections[0]
        let condSection = sections[1]
        let stepSection = sections[2]

        guard initSection.count == 4,
              initSection[0] == .identifier("int"),
              case .identifier(let loopVar) = initSection[1],
              initSection[2] == .symbol("="),
              case .number(let startText) = initSection[3],
              let startValue = parseSafeDecimalLiteral(startText) else {
            return .failure(MetalShaderValidationError(
                item: "unbounded 'for' initializer in Metal shader",
                alternative: "write 'int i = 0' with a non-negative decimal integer literal"
            ))
        }

        guard condSection.count == 3,
              condSection[0] == .identifier(loopVar),
              condSection[1] == .symbol("<") || condSection[1] == .symbol("<="),
              case .number(let endText) = condSection[2],
              let endValue = parseSafeDecimalLiteral(endText) else {
            return .failure(MetalShaderValidationError(
                item: "unbounded 'for' condition in Metal shader",
                alternative: "write '\(loopVar) < N' with a decimal integer literal N <= \(maximumMetalShaderLoopIterations)"
            ))
        }
        let inclusive = condSection[1] == .symbol("<=")

        let stepValue: Int
        if stepSection == [.identifier(loopVar), .symbol("++")] || stepSection == [.symbol("++"), .identifier(loopVar)] {
            stepValue = 1
        } else if stepSection.count == 3,
                  stepSection[0] == .identifier(loopVar),
                  stepSection[1] == .symbol("+="),
                  case .number(let stepText) = stepSection[2],
                  let parsedStep = parseSafeDecimalLiteral(stepText),
                  parsedStep >= 1,
                  parsedStep <= maximumMetalShaderLoopIterations {
            stepValue = parsedStep
        } else {
            return .failure(MetalShaderValidationError(
                item: "unsupported 'for' increment in Metal shader",
                alternative: "use '\(loopVar)++' or '\(loopVar) += k' with a positive decimal literal"
            ))
        }

        let iterations: Int
        if inclusive {
            iterations = endValue < startValue ? 0 : ((endValue - startValue) / stepValue) + 1
        } else {
            iterations = endValue <= startValue ? 0 : ((endValue - startValue - 1) / stepValue) + 1
        }

        guard iterations <= maximumMetalShaderLoopIterations else {
            return .failure(MetalShaderValidationError(
                item: "Metal shader loop runs \(iterations) iterations (limit \(maximumMetalShaderLoopIterations))",
                alternative: "reduce the loop bound to at most \(maximumMetalShaderLoopIterations)"
            ))
        }

        return .success((iterations: max(iterations, 1), variable: loopVar))
    }

    private static func parseSafeDecimalLiteral(_ text: String) -> Int? {
        guard !text.isEmpty, text.count <= 5 else { return nil }
        if text.count > 1 && text.first == "0" {
            return nil
        }
        guard text.utf8.allSatisfy({ $0 >= 48 && $0 <= 57 }) else { return nil }
        guard let value = Int(text), value >= 0, value <= maximumLoopLiteralValue else { return nil }
        return value
    }
}
