#!/usr/bin/env bash
# Lab check for M00-E08 (reading Python): which register read_hpt.py reads, whether read_hpt.py writes to the PLC,
# and which number two big-endian bytes hold (a high byte that is not zero). The answer to question 1 comes from the script itself, so the check follows the file.
set -u
HERE="$(cd "$(dirname "$0")/.." && pwd)"
want=$(sed -n 's/.*read_holding_registers(\([0-9]*\).*/\1/p' "$HERE/tools/read_hpt.py" | head -n1)
[ -n "$want" ] || { echo "tools/read_hpt.py is missing or changed. Run git restore tools in the labs folder."; exit 1; }
echo
echo "Open tools/read_hpt.py (or /course/tools/read_hpt.py in the attacker terminal) and read it."
printf 'Question 1: which holding register does read_hpt.py read? Type the number: '
read -r a1 || a1=""; a1=$(printf '%s' "$a1" | tr -d ' ')
printf 'Question 2: does read_hpt.py write anything to the PLC? Type yes or no: '
read -r a2 || a2=""; a2=$(printf '%s' "$a2" | tr -d ' ' | tr 'A-Z' 'a-z')
printf 'Question 3: a register arrives as the bytes 02 0A, high byte first. Which number is it? '
read -r a3 || a3=""; a3=$(printf '%s' "$a3" | tr -d ' ')
ok=0
if [ "$a1" = "$want" ]; then echo "Question 1 correct: register $want, the pressure of the high-pressure tank."
else echo "Question 1 not quite: find the line that calls read_holding_registers. The first number in it is the register."; ok=1; fi
case "$a2" in
  no|n) echo "Question 2 correct: read_hpt.py only calls read_holding_registers, so it changes nothing. A script that writes would call write_register." ;;
  *) echo "Question 2 not quite: look for a call that writes, such as write_register. A script that only calls read_holding_registers changes nothing."; ok=1 ;;
esac
if [ "$a3" = "522" ]; then echo "Question 3 correct: 2 x 256 + 10 = 522."
else echo "Question 3 not quite: the high byte counts 256 for each step, then add the low byte. A is ten."; ok=1; fi
[ "$ok" -eq 0 ] && echo "The Python check is passed."
exit "$ok"
