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
