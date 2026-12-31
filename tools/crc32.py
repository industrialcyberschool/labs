"""Print the CRC-32 of each file given, as many tools and devices compute it (the zlib / IEEE 802.3 CRC-32).

Course lab tool (M05-E05). A CRC catches accidental damage; it is not proof against a change made on purpose.
    python3 crc32.py m05-approved.st m05-delivered.st
"""
import sys
import zlib

if len(sys.argv) < 2:
    sys.exit("usage: python3 crc32.py FILE [FILE ...]")
for name in sys.argv[1:]:
    try:
        with open(name, "rb") as f:
            print(f"{zlib.crc32(f.read()) & 0xFFFFFFFF:08x}  {name}")
    except OSError as e:
        print(f"crc32.py: {name}: {e.strerror}", file=sys.stderr)
