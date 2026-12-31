#!/usr/bin/env bash
# Lab check for M02-E05 (the control room): which lab container plays which role (controller, HMI, historian,
# engineering workstation), the PLC's address from compose.yml, and where the compressor logic runs.
# The address comes from compose.yml itself, so the check follows the file.
set -u
HERE="$(cd "$(dirname "$0")/.." && pwd)"
want=$(awk '/^  openplc:/{f=1} f&&/ipv4_address:/{print $2; exit}' "$HERE/compose.yml")
[ -n "$want" ] || { echo "compose.yml is missing or changed. Run git restore compose.yml in the labs folder."; exit 1; }
echo
echo "Use docker ps and compose.yml (grep, from the toolbox) to answer. Type a container's short name, such as hwio."
ask() { printf '%s ' "$1" >&2; read -r a || a=""; printf '%s' "$a" | tr -d ' ' | tr 'A-Z' 'a-z' | sed 's/^ics-lab-//; s/-1$//'; }
a1=$(ask "Question 1: which container is the controller (the PLC)? Type its name:")
a2=$(ask "Question 2: which container is the HMI? Type its name:")
a3=$(ask "Question 3: which container plays the historian? Type its name, or none:")
a4=$(ask "Question 4: which container is the engineering workstation (not started in the base lab)? Type its name:")
a5=$(ask "Question 5: which address does compose.yml give the PLC? Type the address:")
a6=$(ask "Question 6: where does the compressor logic run? a) fuxa, b) openplc, c) hwio. Type a, b or c:")
ok=0
[ "$a1" = openplc ] && echo "Question 1 correct: openplc runs the PLC program." \
  || { echo "Question 1 not quite: look for the container named after the PLC software."; ok=1; }
[ "$a2" = fuxa ] && echo "Question 2 correct: fuxa is the HMI, which polls the PLC every second." \
  || { echo "Question 2 not quite: the HMI is the operator's screen, the lab page on port 1881 that shows the tanks and the compressor."; ok=1; }
case "$a3" in none|no|nothing|-|nocontainer) true ;; *) false ;; esac && echo "Question 3 correct: the course lab has no historian. opcua mirrors values, the kind of interface a historian reads." \
  || { echo "Question 3 not quite: a historian stores values over time. Does any lab container do that?"; ok=1; }
[ "$a4" = engineeringws ] && echo "Question 4 correct: engineeringws, in the engineering and full profiles only." \
  || { echo "Question 4 not quite: it is in compose.yml but not in docker ps. grep for engineering in compose.yml."; ok=1; }
[ "$a5" = "$want" ] && echo "Question 5 correct: the PLC is at $want." \
  || { echo "Question 5 not quite: grep -n -A 5 'openplc:' compose.yml shows the PLC's block. Look for ipv4_address."; ok=1; }
[ "$a6" = b ] && echo "Question 6 correct: the logic runs in the PLC; the HMI shows values and sends commands." \
  || { echo "Question 6 not quite: the HMI shows values and sends commands, and hwio is the simulated plant. The program runs in the PLC."; ok=1; }
[ "$ok" -eq 0 ] && echo "The control room check is passed."
exit "$ok"
