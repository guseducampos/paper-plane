#!/bin/zsh
set -euo pipefail

cd "$(dirname "$0")/.."
source Scripts/swiftsyntax-mode.sh "$PWD"

if [[ "${1:-}" != "--no-build" ]]; then
    swift build -c release --product paperplane > /dev/null 2>&1 || { echo "release build failed" >&2; exit 2; }
fi

object=${VM_OBJECT:-.build/release/EngineVM.o}
[[ -f "$object" ]] || { echo "missing $object: build in release first" >&2; exit 2; }

typeset -A limits
limits=(
    '_$s8EngineVM7MachineC3run11stepQuantumAA0C6StatusOSi_tF' 0
    '_$s8EngineVM7MachineC14performBinding__3raw4refs6offset0A8Bytecode10TrapReasonOSgAH11InstructionV_AMSpySiGSpySpyAA12ObjectHeaderVGSgGSitF' 0
    '_$s8EngineVM7MachineC14performLibrary__3raw4refs0A8Bytecode10TrapReasonOSgAG11InstructionV_ALSpySiGSpySpyAA12ObjectHeaderVGSgGtF' 2
    '_$s8EngineVM7MachineC27performTransactionOperationy0A8Bytecode10TrapReasonOSgAE07LibraryF0O_AA0J9RegistersVtF' 0
    '_$s8EngineVM7MachineC15rearmWriteNotesyyF' 0
    '_$s8EngineVM7MachineC15takeSliceCharge4fromS2i_tF' 0
    '_$s8EngineVM7MachineC9enterView33_DF3859143ABF9CEE92E971AEF39C1707LL4siteSbSi_tF' 0
    '_$s8EngineVM7MachineC12enterElement33_DF3859143ABF9CEE92E971AEF39C1707LL6isText8register3raw4refsS2b_SiSpySiGSpySpyAA12ObjectHeaderVGSgGtF' 0
    '_$s8EngineVM7MachineC8exitView33_DF3859143ABF9CEE92E971AEF39C1707LLyyF' 0
    '_$s8EngineVM7MachineC13loadViewState33_DF3859143ABF9CEE92E971AEF39C1707LL5index6targetSbSi_SpySpyAA12ObjectHeaderVGSgGtF' 0
    '_$s8EngineVM7MachineC14storeViewState33_DF3859143ABF9CEE92E971AEF39C1707LL5index_ySi_SpyAA12ObjectHeaderVGSgtF' 0
    '_$s8EngineVM7MachineC15currentIdentity33_DF3859143ABF9CEE92E971AEF39C1707LLSiyF' 0
    '_$s8EngineVM7MachineC13enterIdentityySbSiF' 0
    '_$s8EngineVM7MachineC9bindingID33_DF3859143ABF9CEE92E971AEF39C1707LL_4kind5placeSiAA13BindingTargetV_0A8Bytecode16ViewArgumentKindOs6UInt64VtF' 0
    '_$s8EngineVM7MachineC8viewNode_5depth7nestingAA04ViewE0VSgSpyAA12ObjectHeaderVGSg_SiAA14ControlNestingOtF' 1
)

failed=0
for symbol in ${(k)limits}; do
    listing=$(xcrun llvm-objdump -d -r --no-show-raw-insn --disassemble-symbols="$symbol" "$object")
    if ! grep -q '^[0-9a-f]* <' <<< "$listing"; then
        echo "symbol not found: $symbol" >&2
        failed=1
        continue
    fi
    begins=$(grep -c '_swift_beginAccess$' <<< "$listing" || true)
    name=$(print -r -- "$symbol" | xcrun swift-demangle --simplified)
    limit=${limits[$symbol]}
    echo "$name: $begins swift_beginAccess call sites (limit $limit)"
    if (( begins > limit )); then
        failed=1
    fi
done

if nm "$object" | grep -q 'MachineC9pushFrame'; then
    echo "pushFrame is compiled as a function of its own, so calls in Machine.run pay for it" >&2
    failed=1
else
    echo "pushFrame: inlined into Machine.run"
fi

run_symbol='_$s8EngineVM7MachineC3run11stepQuantumAA0C6StatusOSi_tF'
selects=$(xcrun llvm-objdump -d --no-show-raw-insn --disassemble-symbols="$run_symbol" "$object" | /usr/bin/awk '
    function number(register) {
        sub(/^[xw]/, "", register)
        return register
    }
    /\t(csel|csinc|csinv|csneg|cinc|cinv|cneg|cset|csetm)\t/ {
        split($0, fields, "\t")
        split(fields[length(fields)], operands, ",")
        target = number(operands[1])
        window = 3
        next
    }
    window > 0 {
        window--
        if ($0 ~ /\tadd\t/ && $0 ~ ("[, ][xw]" target ", (lsl|sxtw|uxtw) #3")) { print }
    }
')
if [[ -n "$selects" ]]; then
    echo "a conditional select feeds an instruction pointer in Machine.run:" >&2
    print -r -- "$selects" >&2
    failed=1
else
    echo "Machine.run: no conditional select feeds an instruction pointer"
fi

binary=${VM_BINARY:-.build/release/paperplane}
if [[ -f "$binary" ]]; then
    text_start=$(xcrun llvm-objdump --section-headers "$binary" | /usr/bin/awk '$2 == "__text" { print $4 }')
    run_address=$(nm "$binary" | /usr/bin/awk -v symbol="$run_symbol" '$3 == symbol { print $1 }')
    if [[ "$run_address" == "$text_start" ]]; then
        echo "Machine.run: linked first, where its speed does not depend on other code"
    else
        echo "Machine.run is linked at ${run_address:-no address}, not at the start of the code ($text_start), so other code can change its speed. Check Scripts/perf/hot-loop.order" >&2
        failed=1
    fi
fi

exit $failed
