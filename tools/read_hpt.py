"""Read the pressure of the high-pressure tank (HPT) from the lab's PLC. It only reads: it never writes.

Run it in the attacker terminal of the course lab:  python3 /course/tools/read_hpt.py
"""
import argparse
import os
import socket
import sys

parser = argparse.ArgumentParser(description="Read the HPT pressure from the lab's PLC (read only).")
parser.add_argument("--host", default="172.18.0.3", help="the PLC's address (default: the lab's PLC, 172.18.0.3)")
parser.add_argument("--port", type=int, default=502, help="the Modbus TCP port (default: 502)")
args = parser.parse_args()

HINT = "Run this in the attacker terminal: your computer has no route into the lab."
# Outside the lab, any address (172.18.0.3 too) can be a real machine on a company network:
# the script sends nothing unless it runs from the read-only course folder in the lab's attacker terminal.
in_lab = socket.gethostname() == "attack-machine" and os.path.realpath(__file__).startswith("/course/tools/")
if not in_lab:
    sys.exit(f"Not in the lab's attacker terminal: here, {args.host} can be another machine.\n" + HINT)
try:
    from pymodbus.client import ModbusTcpClient
except ImportError:
    sys.exit("pymodbus is not installed here.\n" + HINT)

client = ModbusTcpClient(args.host, port=args.port, timeout=3)
if not client.connect():
    sys.exit(f"No connection to {args.host}:{args.port}.\n" + HINT)
reply = client.read_holding_registers(1126, count=1)   # holding register 1126: HPT pressure
client.close()
if reply.isError():
    sys.exit(f"The PLC answered with an error: {reply}")

value = reply.registers[0]
print(f"HPT pressure: {value} bar")
print(f"raw bytes:    {value.to_bytes(2, 'big').hex(' ')}")
