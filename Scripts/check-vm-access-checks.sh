#!/bin/zsh
set -euo pipefail

cd "$(dirname "$0")/.."

if [[ "${1:-}" != "--no-build" ]]; then
    swift build -c release --product dui > /dev/null 2>&1 || { echo "release build failed" >&2; exit 2; }
fi

object=.build/release/EngineVM.o
[[ -f "$object" ]] || { echo "missing $object: build in release first" >&2; exit 2; }

typeset -A limits
limits=(
    '_$s8EngineVM7MachineC3run11stepQuantumAA0C6StatusOSi_tF' 0
    '_$s8EngineVM7MachineC14performBinding__3raw4refs6offset0A8Bytecode10TrapReasonOSgAH11InstructionV_AMSpySiGSpySpyAA12ObjectHeaderVGSgGSitF' 0
    '_$s8EngineVM7MachineC14performLibrary__3raw4refs0A8Bytecode10TrapReasonOSgAG11InstructionV_ALSpySiGSpySpyAA12ObjectHeaderVGSgGtF' 2
    '_$s8EngineVM7MachineC27performTransactionOperationy0A8Bytecode10TrapReasonOSgAE07LibraryF0O_AA0J9RegistersVtF' 0
    '_$s8EngineVM7MachineC15rearmWriteNotesyyF' 0
    '_$s8EngineVM7MachineC15takeSliceCharge4fromS2i_tF' 0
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

exit $failed
