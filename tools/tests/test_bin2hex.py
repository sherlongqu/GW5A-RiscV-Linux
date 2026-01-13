import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import bin2hex  # noqa: E402  (path is adjusted above)


class SwapTests(unittest.TestCase):
    def test_swaps_each_word(self) -> None:
        data = bytes([0x01, 0x02, 0x03, 0x04, 0x05, 0x06, 0x07, 0x08])
        self.assertEqual(
            bin2hex.swap_word_endianness(data),
            bytes([0x04, 0x03, 0x02, 0x01, 0x08, 0x07, 0x06, 0x05]),
        )

    def test_pads_partial_word(self) -> None:
        self.assertEqual(
            bin2hex.swap_word_endianness(bytes([0xAA, 0xBB, 0xCC])),
            bytes([0x00, 0xCC, 0xBB, 0xAA]),
        )

    def test_supports_two_byte_words(self) -> None:
        self.assertEqual(
            bin2hex.swap_word_endianness(bytes([0x11, 0x22, 0x33]), word_size=2),
            bytes([0x22, 0x11, 0x00, 0x33]),
        )

    def test_rejects_invalid_word_size(self) -> None:
        with self.assertRaises(ValueError):
            bin2hex.swap_word_endianness(b"\x00", word_size=0)


class FormatTests(unittest.TestCase):
    def test_formats_one_word_per_line(self) -> None:
        data = bytes([0x97, 0x11, 0x00, 0x00, 0x93, 0x81, 0x41, 0x66])
        self.assertEqual(
            bin2hex.format_words(data, 4),
            "97110000\n93814166\n",
        )

    def test_uppercase(self) -> None:
        self.assertEqual(bin2hex.format_words(b"\xab\xcd", 2, uppercase=True), "ABCD\n")

    def test_rejects_unaligned_data(self) -> None:
        with self.assertRaises(ValueError):
            bin2hex.format_words(b"\x00\x01\x02", 4)

    def test_empty_data(self) -> None:
        self.assertEqual(bin2hex.format_words(b"", 4), "")


class PadTests(unittest.TestCase):
    def test_no_padding_needed(self) -> None:
        self.assertEqual(bin2hex.pad_to_word(b"\x01\x02", 2), b"\x01\x02")

    def test_pads_with_fill(self) -> None:
        self.assertEqual(bin2hex.pad_to_word(b"\x01", 4, 0xFF), b"\x01\xFF\xFF\xFF")

    def test_rejects_invalid_fill(self) -> None:
        with self.assertRaises(ValueError):
            bin2hex.pad_to_word(b"\x01", 4, 0x100)


class ConvertTests(unittest.TestCase):
    def test_convert_writes_swapped_hex(self) -> None:
        import tempfile

        with tempfile.TemporaryDirectory() as directory:
            source = Path(directory) / "firmware.bin"
            destination = Path(directory) / "firmware.hex"
            source.write_bytes(bytes([0x97, 0x11, 0x00, 0x00]))

            count = bin2hex.convert(source, destination)

            self.assertEqual(count, 4)
            self.assertEqual(destination.read_text(encoding="ascii"), "00001197\n")

    def test_convert_can_keep_byte_order(self) -> None:
        import tempfile

        with tempfile.TemporaryDirectory() as directory:
            source = Path(directory) / "firmware.bin"
            destination = Path(directory) / "firmware.hex"
            source.write_bytes(bytes([0x97, 0x11, 0x00, 0x00]))

            bin2hex.convert(source, destination, swap=False)

            self.assertEqual(destination.read_text(encoding="ascii"), "97110000\n")

    def test_check_size_rejects_unaligned_input(self) -> None:
        import tempfile

        with tempfile.TemporaryDirectory() as directory:
            source = Path(directory) / "firmware.bin"
            source.write_bytes(b"\x01\x02\x03")

            with self.assertRaises(ValueError):
                bin2hex.convert(source, Path(directory) / "out.hex", check_size=True)

    def test_rejects_empty_input(self) -> None:
        import tempfile

        with tempfile.TemporaryDirectory() as directory:
            source = Path(directory) / "empty.bin"
            source.write_bytes(b"")

            with self.assertRaises(ValueError):
                bin2hex.convert(source, Path(directory) / "out.hex")


class CommandLineTests(unittest.TestCase):
    def test_cli_uses_default_output_name(self) -> None:
        import contextlib
        import io
        import tempfile

        with tempfile.TemporaryDirectory() as directory:
            source = Path(directory) / "firmware.bin"
            source.write_bytes(bytes([0x01, 0x02, 0x03, 0x04]))

            with contextlib.redirect_stdout(io.StringIO()):
                self.assertEqual(bin2hex.main([str(source)]), 0)

            self.assertEqual((source.with_suffix(".hex")).read_text(), "04030201\n")

    def test_cli_reports_missing_input(self) -> None:
        with self.assertRaises(SystemExit) as raised:
            bin2hex.main(["/nonexistent/firmware.bin"])
        self.assertNotEqual(raised.exception.code, 0)

    def test_cli_check_size_returns_error(self) -> None:
        import tempfile

        with tempfile.TemporaryDirectory() as directory:
            source = Path(directory) / "firmware.bin"
            source.write_bytes(b"\x01\x02\x03")

            with self.assertRaises(SystemExit) as raised:
                bin2hex.main([str(source), "--check-size"])
            self.assertNotEqual(raised.exception.code, 0)


if __name__ == "__main__":
    unittest.main()
