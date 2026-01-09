#!/usr/bin/env bash
# Convert a Segger Embedded Studio firmware image into hw/rtl/firmware.hex.
#
# Usage:
#   ./scripts/package_firmware.sh sw/hello_jlink/Output/Debug/hello_jlink.bin
#   ./scripts/package_firmware.sh firmware.bin hw/rtl/firmware.hex
set -euo pipefail

root_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
bin="${1:?usage: $0 <firmware.bin> [output.hex]}"
out="${2:-${root_dir}/hw/rtl/firmware.hex}"

python3 "${root_dir}/tools/bin2hex.py" "${bin}" -o "${out}" --check-size
echo "remember to re-run synthesis so the new image is baked into the bitstream"
