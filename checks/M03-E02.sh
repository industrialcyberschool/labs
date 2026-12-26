#!/usr/bin/env bash
# Lab check for M03-E02 (the scan cycle): the learner times ten heartbeat periods on the OpenPLC monitoring page
# (it refreshes every 500 ms) and works out one task interval from that time. The course program counts one scan per
# task tick and blinks the heartbeat (coil 0) about 20 scans off and 20 scans on, so one period is about 40 scans and
# ten periods are about 400 scans. With the 50 ms task, ten periods take about 20 s (18 to 22 s count, because a
# stopwatch is not exact), and time ÷ 400 gives one interval of about 50 ms. Question 2 is checked against the learner's
# own question-1 time: expected = time × 1000 ÷ 400 ms, accepted within ±10 % or ±3 ms (whichever is larger), and never
# outside 40 to 60 ms. If question 1 has no number, 20 s is the reference.
# A self-check: it asks three questions, reads nothing from the lab and changes nothing in it.
set -u
echo
echo "This is a self-check of your own measurement. It changes nothing in the lab."
echo "Open the OpenPLC monitoring page and watch the heartbeat. One period is one off and one on."
echo "Type only the number for each question (for example 20 or 20.5)."
# The first number in the answer: "about 20 s", "~20", "20,5 sec", "coil 0" or "%QX0.0" all work. Empty if none.
num() { printf '%s' "$1" | tr ',' '.' | grep -oE '[0-9]+(\.[0-9]+)?' | head -n1; }
ask() { printf '%s ' "$1" >&2; read -r a || a=""; num "$a"; }
# between VALUE LOW HIGH: true if LOW <= VALUE <= HIGH (decimals allowed)
between() { [ -n "$1" ] && awk -v v="$1" -v lo="$2" -v hi="$3" 'BEGIN { exit !(v >= lo && v <= hi) }'; }
a1=$(ask "Question 1: how many seconds did ten heartbeat periods take on your stopwatch?")
a2=$(ask "Question 2: from your time, how many milliseconds does one task interval take?")
a3=$(ask "Question 3: which coil number is the heartbeat?")
ok=0
if between "$a1" 18 22; then
  echo "Question 1 correct: about 20 s for ten periods."
elif between "$a1" 1.5 2.5; then
  echo "Question 1 not quite: that sounds like one period. Time ten periods: start when it turns on, stop at the tenth turn-on after that."; ok=1
else
  echo "Question 1 not quite: start the stopwatch when the heartbeat turns on, and stop it at the tenth turn-on after that. Type only the number of seconds."; ok=1
fi
# The expected interval from the learner's own time (20 s if question 1 had no number), and the tolerance.
t1=${a1:-20}
exp=$(awk -v t="$t1" 'BEGIN { printf "%.4f", t * 1000 / 400 }')
tol=$(awk -v e="$exp" 'BEGIN { d = e * 0.10; if (d < 3) d = 3; printf "%.4f", d }')
lo=$(awk -v e="$exp" -v d="$tol" 'BEGIN { printf "%.4f", e - d }')
hi=$(awk -v e="$exp" -v d="$tol" 'BEGIN { printf "%.4f", e + d }')
# 40 or 400 (also 40.0) is a scan count, not an interval; this is tested before the range test.
if [ -n "$a2" ] && awk -v v="$a2" 'BEGIN { exit !(v == 40 || v == 400) }'; then
  echo "Question 2 not quite: $a2 is a number of scans. Divide your own time from question 1, in milliseconds, by 400 scans (ten periods of about 40 scans)."; ok=1
elif between "$a2" "$lo" "$hi" && between "$a2" 40 60; then
  echo "Question 2 correct: ten periods are about 400 scans, so your time ÷ 400 gives one task interval."
elif between "$a2" "$lo" "$hi"; then
  echo "Question 2 not quite: your result fits your time, but one task interval lies between 40 and 60 ms. Time the ten periods again, from one turn-on to the tenth turn-on after it."; ok=1
else
  echo "Question 2 not quite: turn your own time from question 1 into milliseconds, then divide it by the number of scans in ten periods (about 40 scans each). Type only the number."; ok=1
fi
if [ -n "$a3" ] && awk -v v="$a3" 'BEGIN { exit !(v == 0) }'; then
  echo "Question 3 correct: the heartbeat is %QX0.0, coil 0."
else
  echo "Question 3 not quite: look at the heartbeat's address in the program (%QX0.?). In byte 0, the bit number is the coil number."; ok=1
fi
[ "$ok" -eq 0 ] && echo "The scan cycle check is passed."
exit "$ok"
