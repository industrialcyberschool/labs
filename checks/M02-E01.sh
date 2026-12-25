#!/usr/bin/env bash
# Lab check for M02-E01 (what is a PLC?): the parts of the compressor loop in the course plant, the two pressures at
# which the compressor starts and stops, the condition on the storage tank, and which device decides.
# Values from CybICS v1.2.8 software/OpenPLC/cybICS.st (compressor latch), observed live 2026-12-24.
set -u
echo
echo "Watch one compressor cycle in the plant view first (./lab status prints its address), then answer."
ask() { printf '%s ' "$1" >&2; read -r a || a=""; printf '%s' "$a" | tr -d ' ' | tr 'A-Z' 'a-z'; }
num() { ask "$1" | tr -cd '0-9'; }   # number questions: "60 bar" counts as 60 (G3 M02, red team)
a1=$(ask "Question 1: which pressure does the PLC compare with 60 and 90 bar? a) the storage tank (GST) pressure, b) the high-pressure tank (HPT) pressure, c) the system valve. Type a, b or c:")
a2=$(ask "Question 2: which device is the actuator in this loop? a) the compressor, b) the HMI, c) the blowout valve. Type a, b or c:")
a3=$(num "Question 3: below which HPT pressure does the compressor start? Type the number:")
a4=$(num "Question 4: at which HPT pressure does it stop? Type the number:")
a5=$(num "Question 5: the compressor runs only while the storage tank holds more than how many bar? Type the number:")
a6=$(ask "Question 6: which device decides when the compressor runs? a) the HMI, b) the PLC, c) the plant view. Type a, b or c:")
ok=0
[ "$a1" = b ] && echo "Question 1 correct: the sensor is the pressure in the high-pressure tank." \
  || { echo "Question 1 not quite: the PLC starts and stops the compressor by the pressure of the tank that it fills."; ok=1; }
[ "$a2" = a ] && echo "Question 2 correct: the compressor is the actuator, because it changes the pressure." \
  || { echo "Question 2 not quite: the actuator is the device that acts on the process when the PLC tells it to."; ok=1; }
case "$a3" in 60|59) echo "Question 3 correct: it starts below 60 bar, which you see at 59." ;;
  *) echo "Question 3 not quite: watch the HPT value at the moment the compressor's light turns on."; ok=1 ;; esac
[ "$a4" = 90 ] && echo "Question 4 correct: it stops at 90 bar." \
  || { echo "Question 4 not quite: watch the HPT value at the moment the compressor's light turns off."; ok=1; }
case "$a5" in 50) echo "Question 5 correct: more than 50 bar in the storage tank." ;;
  *) echo "Question 5 not quite: the second input of the loop is the storage tank. The episode's program line has the number."; ok=1 ;; esac
[ "$a6" = b ] && echo "Question 6 correct: the PLC decides; the HMI shows values and sends commands." \
  || { echo "Question 6 not quite: the logic is not in the HMI or in the plant view."; ok=1; }
[ "$ok" -eq 0 ] && echo "The control loop check is passed."
exit "$ok"
