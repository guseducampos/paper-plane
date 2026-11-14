import EngineIR

struct SortBuilder {
    let locals: LoopLocals
    let element: TypeRef
    let elements: Variable
    let buffer: Variable
    let ordered: (Expr, Expr) -> Expr

    var at: Int32 { locals.at }

    func int(_ value: Int) -> Expr { locals.integer(value) }
    func read(_ variable: Variable) -> Expr { locals.read(variable) }
    func local(_ name: String, _ type: TypeRef = .int) -> Variable { locals.variable(name, type) }

    func add(_ left: Expr, _ right: Expr) -> Expr { Expr(.arithmetic(.add, left, right), type: .int, position: at) }
    func subtract(_ left: Expr, _ right: Expr) -> Expr { Expr(.arithmetic(.subtract, left, right), type: .int, position: at) }
    func multiply(_ left: Expr, _ right: Expr) -> Expr { Expr(.arithmetic(.multiply, left, right), type: .int, position: at) }
    func divide(_ left: Expr, _ right: Expr) -> Expr { Expr(.arithmetic(.divide, left, right), type: .int, position: at) }
    func remainder(_ left: Expr, _ right: Expr) -> Expr { Expr(.arithmetic(.remainder, left, right), type: .int, position: at) }

    func compare(_ comparison: ComparisonOperator, _ left: Expr, _ right: Expr) -> Expr {
        Expr(.comparison(comparison, left, right), type: .bool, position: at)
    }

    func both(_ left: Expr, _ right: Expr) -> Expr { Expr(.logicalAnd(left, right), type: .bool, position: at) }
    func not(_ value: Expr) -> Expr { Expr(.logicalNot(value), type: .bool, position: at) }
    func minimum(_ left: Expr, _ right: Expr) -> Expr { Expr(.builtin(.minimum, [left, right]), type: .int, position: at) }

    func count(_ array: Variable) -> Expr { Expr(.builtin(.arrayCount, [read(array)]), type: .int, position: at) }

    func item(_ array: Variable, _ index: Expr) -> Expr {
        Expr(.subscriptGet(read(array), index), type: array === elements || array === buffer ? element : .int, position: at)
    }

    func store(_ array: Variable, _ index: Expr, _ value: Expr) -> Stmt {
        .assign(target: item(array, index), value: value, position: at)
    }

    func append(_ array: Variable, _ value: Expr) -> Stmt {
        .expression(Expr(.builtin(.arrayAppend, [read(array), value]), type: .void, position: at))
    }

    func remove(_ array: Variable, at index: Expr) -> Stmt {
        let type: TypeRef = array === buffer ? element : .int
        return .expression(Expr(.builtin(.arrayRemoveAt, [read(array), index]), type: type, position: at))
    }

    func declare(_ variable: Variable, _ value: Expr) -> Stmt { .declare(variable, value) }
    func assign(_ variable: Variable, _ value: Expr) -> Stmt { locals.assign(variable, value) }
    func increment(_ variable: Variable, by amount: Int = 1) -> Stmt { assign(variable, add(read(variable), int(amount))) }

    func loop(while condition: Expr, _ body: (JumpTarget) -> [Stmt]) -> Stmt {
        let target = JumpTarget()
        return .whileLoop([.boolean(condition)], body: body(target), target: target)
    }

    func when(_ condition: Expr, _ then: [Stmt], otherwise: [Stmt] = []) -> Stmt {
        .ifElse([.boolean(condition)], then: then, otherwise: otherwise)
    }

    func swap(_ first: Expr, _ second: Expr) -> [Stmt] {
        let held = locals.variable("$held", element)
        return [declare(held, item(elements, first)), store(elements, first, item(elements, second)), store(elements, second, read(held))]
    }

    func insertionSort(low: Expr, high: Expr, sortedEnd start: Expr) -> [Stmt] {
        let sortedEnd = local("$sortedEnd")
        let moving = local("$moving")
        let before = local("$before")
        let inner = JumpTarget()
        let step: [Stmt] = [
            declare(before, subtract(read(moving), int(1))),
            when(not(ordered(item(elements, read(moving)), item(elements, read(before)))), [.breakTo(inner)]),
        ] + swap(read(moving), read(before)) + [assign(moving, read(before))]
        return [
            declare(sortedEnd, start),
            loop(while: compare(.notEqual, read(sortedEnd), high)) { _ in
                [
                    declare(moving, read(sortedEnd)),
                    .repeatWhile(body: step, condition: compare(.notEqual, read(moving), low), target: inner),
                    increment(sortedEnd),
                ]
            },
        ]
    }

    func reverse(low: Expr, high: Expr) -> [Stmt] {
        let first = local("$first")
        let last = local("$last")
        return [
            declare(first, low),
            declare(last, high),
            loop(while: compare(.less, read(first), read(last))) { _ in
                [assign(last, subtract(read(last), int(1)))] + swap(read(first), read(last)) + [increment(first)]
            },
        ]
    }

    func minimumRunLength(of total: Expr, into result: Variable) -> [Stmt] {
        let bits = local("$bits")
        let remaining = local("$remaining")
        let power = local("$power")
        let offset = local("$offset")
        return [
            declare(result, total),
            when(compare(.greaterOrEqual, total, int(64)), [
                declare(remaining, total),
                declare(bits, int(0)),
                loop(while: compare(.greater, read(remaining), int(0))) { _ in
                    [assign(remaining, divide(read(remaining), int(2))), increment(bits)]
                },
                declare(offset, subtract(read(bits), int(6))),
                declare(power, int(1)),
                loop(while: compare(.greater, read(offset), int(0))) { _ in
                    [assign(power, multiply(read(power), int(2))), assign(offset, subtract(read(offset), int(1)))]
                },
                assign(result, divide(total, read(power))),
                when(compare(.notEqual, remainder(total, read(power)), int(0)), [increment(result)]),
            ]),
        ]
    }

    func findNextRun(from start: Expr, total: Expr, end: Variable, descending: Variable) -> [Stmt] {
        let previous = local("$previous")
        let current = local("$current")
        let scan = JumpTarget()
        let comparesDescending = compare(.equal, read(descending), ordered(item(elements, read(current)), item(elements, read(previous))))
        return [
            declare(previous, start),
            declare(current, add(start, int(1))),
            declare(descending, Expr(.boolLiteral(false), type: .bool, position: at)),
            when(compare(.less, read(current), total), [
                assign(descending, ordered(item(elements, read(current)), item(elements, read(previous)))),
                .repeatWhile(
                    body: [assign(previous, read(current)), increment(current)],
                    condition: both(compare(.less, read(current), total), comparesDescending),
                    target: scan
                ),
            ]),
            declare(end, read(current)),
        ]
    }

    func merge(low: Expr, middle: Expr, high: Expr) -> [Stmt] {
        let lowCount = local("$lowCount")
        let highCount = local("$highCount")
        let destinationLow = local("$destinationLow")
        let bufferLow = local("$bufferLow")
        let bufferHigh = local("$bufferHigh")
        let sourceLow = local("$sourceLow")
        let destinationHigh = local("$destinationHigh")
        let sourceHigh = local("$sourceHigh")
        let emptyBuffer = Expr(.builtin(.arrayRemoveAll, [read(buffer)]), type: .void, position: at)
        let fillFromLow = copyIntoBuffer(from: low, to: middle)
        let fillFromHigh = copyIntoBuffer(from: middle, to: high)
        let forward: [Stmt] = fillFromLow + [
            assign(bufferHigh, read(lowCount)),
            declare(sourceLow, middle),
            loop(while: both(compare(.less, read(bufferLow), read(bufferHigh)), compare(.less, read(sourceLow), high))) { _ in
                [
                    when(
                        ordered(item(elements, read(sourceLow)), item(buffer, read(bufferLow))),
                        [store(elements, read(destinationLow), item(elements, read(sourceLow))), increment(sourceLow)],
                        otherwise: [store(elements, read(destinationLow), item(buffer, read(bufferLow))), increment(bufferLow)]
                    ),
                    increment(destinationLow),
                ]
            },
        ]
        let backward: [Stmt] = fillFromHigh + [
            assign(bufferHigh, read(highCount)),
            declare(destinationHigh, high),
            declare(sourceHigh, middle),
            assign(destinationLow, middle),
            loop(while: both(compare(.greater, read(bufferHigh), read(bufferLow)), compare(.greater, read(sourceHigh), low))) { _ in
                [
                    assign(destinationHigh, subtract(read(destinationHigh), int(1))),
                    when(
                        ordered(item(buffer, subtract(read(bufferHigh), int(1))), item(elements, subtract(read(sourceHigh), int(1)))),
                        [
                            assign(sourceHigh, subtract(read(sourceHigh), int(1))),
                            store(elements, read(destinationHigh), item(elements, read(sourceHigh))),
                            assign(destinationLow, subtract(read(destinationLow), int(1))),
                        ],
                        otherwise: [
                            assign(bufferHigh, subtract(read(bufferHigh), int(1))),
                            store(elements, read(destinationHigh), item(buffer, read(bufferHigh))),
                        ]
                    ),
                ]
            },
        ]
        let remaining = local("$remaining")
        return [
            declare(lowCount, subtract(middle, low)),
            declare(highCount, subtract(high, middle)),
            declare(destinationLow, low),
            declare(bufferLow, int(0)),
            declare(bufferHigh, int(0)),
            .expression(emptyBuffer),
            when(compare(.less, read(lowCount), read(highCount)), forward, otherwise: backward),
            declare(remaining, int(0)),
            loop(while: compare(.less, add(read(bufferLow), read(remaining)), read(bufferHigh))) { _ in
                [
                    store(elements, add(read(destinationLow), read(remaining)), item(buffer, add(read(bufferLow), read(remaining)))),
                    increment(remaining),
                ]
            },
        ]
    }

    private func copyIntoBuffer(from start: Expr, to end: Expr) -> [Stmt] {
        let copied = local("$copied")
        return [
            declare(copied, start),
            loop(while: compare(.less, read(copied), end)) { _ in
                [append(buffer, item(elements, read(copied))), increment(copied)]
            },
        ]
    }

    func mergeRuns(at index: Expr, starts: Variable, ends: Variable) -> [Stmt] {
        let position = local("$runIndex")
        let low = local("$low")
        let middle = local("$middle")
        let high = local("$high")
        return [
            declare(position, index),
            declare(low, item(starts, subtract(read(position), int(1)))),
            declare(middle, item(starts, read(position))),
            declare(high, item(ends, read(position))),
        ] + merge(low: read(low), middle: read(middle), high: read(high)) + [
            store(ends, subtract(read(position), int(1)), read(high)),
            remove(starts, at: read(position)),
            remove(ends, at: read(position)),
        ]
    }

    func mergeTopRuns(starts: Variable, ends: Variable) -> Stmt {
        let last = local("$lastRun")
        func size(_ index: Expr) -> Expr { subtract(item(ends, index), item(starts, index)) }
        func back(_ amount: Int) -> Expr { subtract(read(last), int(amount)) }
        return loop(while: compare(.greater, count(starts), int(1))) { target in
            func shrink() -> Stmt { when(compare(.less, size(back(2)), size(read(last))), [assign(last, back(1))]) }
            let firstRule = both(compare(.greaterOrEqual, read(last), int(3)), compare(.lessOrEqual, size(back(3)), add(size(back(2)), size(back(1)))))
            let secondRule = both(compare(.greaterOrEqual, read(last), int(2)), compare(.lessOrEqual, size(back(2)), add(size(back(1)), size(read(last)))))
            let thirdRule = compare(.lessOrEqual, size(back(1)), size(read(last)))
            return [
                declare(last, subtract(count(starts), int(1))),
                when(firstRule, [shrink()], otherwise: [
                    when(secondRule, [shrink()], otherwise: [when(thirdRule, [], otherwise: [.breakTo(target)])]),
                ]),
            ] + mergeRuns(at: read(last), starts: starts, ends: ends)
        }
    }

    func sort(total: Variable) -> [Stmt] {
        let minimumRun = local("$minimumRun")
        let starts = local("$runStarts", .array(.int))
        let ends = local("$runEnds", .array(.int))
        let start = local("$start")
        let end = local("$end")
        let descending = local("$descending", .bool)
        let newEnd = local("$newEnd")
        let emptyRuns = Expr(.arrayLiteral([]), type: .array(.int), position: at)
        let runs: [Stmt] = [
            declare(starts, emptyRuns),
            declare(ends, emptyRuns),
            declare(start, int(0)),
            loop(while: compare(.less, read(start), read(total))) { _ in
                findNextRun(from: read(start), total: read(total), end: end, descending: descending) + [
                    when(read(descending), reverse(low: read(start), high: read(end))),
                    when(
                        both(compare(.less, read(end), read(total)), compare(.less, subtract(read(end), read(start)), read(minimumRun))),
                        [declare(newEnd, minimum(read(total), add(read(start), read(minimumRun))))]
                            + insertionSort(low: read(start), high: read(newEnd), sortedEnd: read(end))
                            + [assign(end, read(newEnd))]
                    ),
                    append(starts, read(start)),
                    append(ends, read(end)),
                    mergeTopRuns(starts: starts, ends: ends),
                    assign(start, read(end)),
                ]
            },
            loop(while: compare(.greater, count(starts), int(1))) { _ in
                mergeRuns(at: subtract(count(starts), int(1)), starts: starts, ends: ends)
            },
        ]
        let small = when(compare(.greater, read(total), int(0)), insertionSort(low: int(0), high: read(total), sortedEnd: int(1)))
        return minimumRunLength(of: read(total), into: minimumRun) + [
            when(compare(.lessOrEqual, read(total), read(minimumRun)), [small], otherwise: runs),
        ]
    }
}
