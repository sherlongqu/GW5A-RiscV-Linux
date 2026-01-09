#!/usr/bin/env bash
# Regenerate hw/rtl/vexriscv.v from the SpinalHDL generator.
#
# Requirements:
#   - a VexRiscv checkout with submodules, JDK 11+ and sbt
#   - VEXRISCV_DIR pointing at that checkout
set -euo pipefail

root_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
: "${VEXRISCV_DIR:?set VEXRISCV_DIR to a VexRiscv checkout}"

demo_dir="${VEXRISCV_DIR}/src/main/scala/vexriscv/demo"
if [[ ! -d "${demo_dir}" ]]; then
    echo "error: ${demo_dir} does not exist" >&2
    exit 1
fi

echo "copying generator to ${demo_dir}"
cp "${root_dir}/scala/GenLAKKA_micro_dbg.scala" "${demo_dir}/GenLAKKA_micro_dbg.scala"

echo "running sbt (this may take a few minutes)"
(
    cd "${VEXRISCV_DIR}"
    sbt "runMain vexriscv.demo.GenLAKKA_micro_dbg"
)

generated=""
for candidate in "${VEXRISCV_DIR}/VexRiscv.v" "${VEXRISCV_DIR}/LAKKA_new.v"; do
    if [[ -f "${candidate}" ]]; then
        generated="${candidate}"
        break
    fi
done

if [[ -z "${generated}" ]]; then
    echo "error: generated Verilog not found; check the sbt output" >&2
    exit 1
fi

cp "${generated}" "${root_dir}/hw/rtl/vexriscv.v"
echo "updated hw/rtl/vexriscv.v from ${generated}"
echo "run 'make lint' and 'make sim' before committing"
