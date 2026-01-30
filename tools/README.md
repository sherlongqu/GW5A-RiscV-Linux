# Host tools

## bin2hex.py

Converts a raw firmware `.bin` into the word-wide hex format read by
`$readmemh`. The default mode reverses the bytes of every 32-bit word because the
firmware is little-endian while `$readmemh` treats each line as one word.

```bash
python3 tools/bin2hex.py firmware.bin
python3 tools/bin2hex.py firmware.bin -o hw/rtl/firmware.hex
python3 tools/bin2hex.py firmware.bin --word-size 2 --uppercase
```

Options:

| Option | Description |
| ------ | ----------- |
| `-o`, `--output` | output file (default: input with `.hex`) |
| `--word-size` | bytes per word, default 4 |
| `--no-swap` | keep the original byte order |
| `--uppercase` | write uppercase hex digits |
| `--fill` | pad byte for an incomplete last word |
| `--check-size` | fail instead of padding |
| `--quiet` | suppress the summary |

The last word is padded with `0x00` bytes by default.

## Tests

```bash
python3 -m unittest discover -s tools/tests -v
```

The suite covers byte swapping, padding, formatting, the CLI defaults and error
paths. It uses only the Python standard library.
