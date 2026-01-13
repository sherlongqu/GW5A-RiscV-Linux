#!/usr/bin/env python3
"""Convert a raw firmware image into a word-wide hex file for $readmemh.

The VexRiscv block RAM is initialized with ``$readmemh``, which reads one
32-bit word per line.  A little-endian firmware binary stores the least
significant byte first, so the bytes of every word have to be reversed before
the word is printed.  This tool performs that conversion and optionally pads
short images, changes the word size, or disables the byte swap.

Examples:
    python3 tools/bin2hex.py firmware.bin
    python3 tools/bin2hex.py firmware.bin -o hw/rtl/firmware.hex
    python3 tools/bin2hex.py firmware.bin --word-size 2 --uppercase
"""

from __future__ import annotations

import argparse
import sys
from pathlib import Path

__version__ = "1.0.0"

DEFAULT_WORD_SIZE = 4
DEFAULT_FILL = 0x00


def swap_word_endianness(data: bytes, word_size: int = DEFAULT_WORD_SIZE) -> bytes:
    """Reverse the byte order inside every word.

    The last word is padded with zero bytes when the input length is not a
    multiple of ``word_size``.
    """
    if word_size < 1:
        raise ValueError("word_size must be at least 1")

    remainder = len(data) % word_size
    if remainder:
        data = data + bytes(word_size - remainder)

    swapped = bytearray()
    for offset in range(0, len(data), word_size):
        swapped.extend(reversed(data[offset:offset + word_size]))
    return bytes(swapped)


def pad_to_word(data: bytes, word_size: int, fill: int = DEFAULT_FILL) -> bytes:
    """Pad ``data`` with ``fill`` bytes until its length is word aligned."""
    if word_size < 1:
        raise ValueError("word_size must be at least 1")
    if not 0 <= fill <= 0xFF:
        raise ValueError("fill must be a byte value")
    remainder = len(data) % word_size
    if not remainder:
        return data
    return data + bytes([fill]) * (word_size - remainder)


def format_words(data: bytes, word_size: int, uppercase: bool = False) -> str:
    """Render ``data`` as one hexadecimal word per line."""
    if word_size < 1:
        raise ValueError("word_size must be at least 1")
    if len(data) % word_size:
        raise ValueError("data length must be a multiple of word_size")

    lines = []
    for offset in range(0, len(data), word_size):
        text = data[offset:offset + word_size].hex()
        lines.append(text.upper() if uppercase else text)
    return "".join(line + "\n" for line in lines)


def convert(
    source: Path,
    destination: Path,
    *,
    word_size: int = DEFAULT_WORD_SIZE,
    swap: bool = True,
    uppercase: bool = False,
    fill: int = DEFAULT_FILL,
    check_size: bool = False,
) -> int:
    """Convert ``source`` into ``destination`` and return the byte count."""
    raw = source.read_bytes()
    if not raw:
        raise ValueError(f"{source} is empty")

    if check_size and len(raw) % word_size:
        raise ValueError(
            f"{source} is {len(raw)} bytes, which is not a multiple of {word_size}"
        )

    padded = pad_to_word(raw, word_size, fill)
    if swap:
        padded = swap_word_endianness(padded, word_size)

    destination.write_text(format_words(padded, word_size, uppercase), encoding="ascii")
    return len(raw)


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        description="Convert a raw RISC-V firmware image into a $readmemh hex file.",
        formatter_class=argparse.ArgumentDefaultsHelpFormatter,
    )
    parser.add_argument("source", type=Path, help="input binary file")
    parser.add_argument(
        "-o",
        "--output",
        type=Path,
        help="output hex file (default: input with a .hex suffix)",
    )
    parser.add_argument(
        "--word-size",
        type=int,
        default=DEFAULT_WORD_SIZE,
        help="bytes per memory word",
    )
    parser.add_argument(
        "--no-swap",
        action="store_true",
        help="keep the original byte order inside each word",
    )
    parser.add_argument(
        "--uppercase",
        action="store_true",
        help="write uppercase hexadecimal digits",
    )
    parser.add_argument(
        "--fill",
        type=lambda value: int(value, 0),
        default=DEFAULT_FILL,
        help="pad byte for an incomplete last word",
    )
    parser.add_argument(
        "--check-size",
        action="store_true",
        help="fail instead of padding when the input is not word aligned",
    )
    parser.add_argument(
        "--quiet",
        action="store_true",
        help="do not print the conversion summary",
    )
    parser.add_argument("--version", action="version", version=f"%(prog)s {__version__}")
    return parser


def main(argv: list[str] | None = None) -> int:
    parser = build_parser()
    args = parser.parse_args(argv)

    source: Path = args.source
    if not source.is_file():
        parser.error(f"input file not found: {source}")

    destination: Path = args.output or source.with_suffix(".hex")

    try:
        byte_count = convert(
            source,
            destination,
            word_size=args.word_size,
            swap=not args.no_swap,
            uppercase=args.uppercase,
            fill=args.fill,
            check_size=args.check_size,
        )
    except (OSError, ValueError) as error:
        parser.error(str(error))

    if not args.quiet:
        print(f"{source} -> {destination} ({byte_count} bytes, {args.word_size}-byte words)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
