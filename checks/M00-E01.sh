#!/usr/bin/env bash
# Lab check for M00-E01 (the shell): find the PLC's address in compose.yml, and write it into practice/notes.txt
# as the line plc=<address>. A self-check: it changes nothing in the lab.
set -u
HERE="$(cd "$(dirname "$0")/.." && pwd)"
want=$(grep -A 6 '^  openplc:' "$HERE/compose.yml" | sed -n 's/.*ipv4_address: *//p' | head -n1)
echo
printf 'What is the IP address of the PLC (openplc) in compose.yml? Type it: '
read -r ans || ans=""
ans=$(printf '%s' "$ans" | tr -d ' ')
if [ "$ans" != "$want" ]; then
  echo "Not quite. The PLC's part of compose.yml starts with openplc: and its address is a few lines below. Use grep -A with a number of lines."
  exit 1
fi
echo "Correct: the PLC is at $want."
if ! tr -d '\r' < "$HERE/practice/notes.txt" 2>/dev/null | grep -qx "plc=$want"; then   # a Windows editor may add CR
  echo "Now open practice/notes.txt with nano, add the line plc=$want, save with Ctrl-O and Enter, quit with Ctrl-X, and run this check again."
  exit 1
fi
echo "practice/notes.txt has the line plc=$want. The shell check is passed."
exit 0
