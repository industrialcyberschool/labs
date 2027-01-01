#!/usr/bin/env bash
# Lab check for M06-E03 (mapping the course plant on the Purdue levels): three questions.
#   1  the level of five containers, as five digits in this order: hwio, openplc, fuxa, opcua, engineeringws.
#      Accepted: 01222, 01223, 01232, 01233 (the HMI and the OPC UA gateway may sit on level 2 or 3, and the
#      engineering workstation on 2 or 3, each with the episode's reason). Spaces, commas and dashes are ignored.
#   2  the network that the PLC and the attacker terminal share, as address/prefix: read live from Docker (the lab's
#      own network, whatever addresses a test lab uses), never from a constant.
#   3  which part of the traffic rule the read broke: 3 (both: level 4 straight down to level 1, and directly across the
#      gap between levels 3 and 4). The narration does not give this answer.
# ./lab check runs the containment check first. This check only reads Docker's network settings; it changes nothing.
# Then it prints the flag (a self-check, not a secret: it is in this file, like every flag of the course).
set -u
PROJ="${ICS_PROJECT:-ics-lab}"
FLAG="ICS{m06-levels}"   # M06 (owner 2027-01-01: flags are simple)

cid() { docker ps -q --filter label=com.docker.compose.project="$PROJ" --filter label=com.docker.compose.service="$1" | head -n1; }
plc=$(cid openplc); sh=$(cid attack-shell)
[ -n "$plc" ] && [ -n "$sh" ] || { echo "The PLC or the attacker terminal is not running. Run ./lab status, and ./lab reset if needed."; exit 1; }
# the networks of each container, then the subnet of the one they share (the plant network, not the proxy's own)
nets() { docker inspect -f '{{range $k, $v := .NetworkSettings.Networks}}{{$k}} {{end}}' "$1"; }
shared=""
for n in $(nets "$plc"); do case " $(nets "$sh") " in *" $n "*) shared="$n"; break ;; esac; done
[ -n "$shared" ] || { echo "The PLC and the attacker terminal share no network. Run ./lab reset, then this check again."; exit 1; }
subnet=$(docker network inspect -f '{{range .IPAM.Config}}{{.Subnet}} {{end}}' "$shared" | tr ' ' '\n' | grep -E '^[0-9.]+/[0-9]+$' | head -n1)
[ -n "$subnet" ] || { echo "Docker did not report the lab network's subnet. Run ./lab status, then this check again."; exit 1; }

echo
echo "Three questions on the course plant. Type only what each question asks for."
ask() { printf '%s ' "$1" >&2; read -r a || a=""; printf '%s' "$a"; }
a1=$(ask "Question 1: type the level of these five containers, as five digits in this order: hwio, openplc, fuxa, opcua, engineeringws:" | tr -d ' ,;-')
a2=$(ask "Question 2: type the network that the PLC and the attacker terminal share, as address/prefix:" | tr -d ' ')
a3=$(ask "Question 3: the read went from the office PC's level straight to level 1. Which part of the traffic rule did it break? Type 1 for 'level 4 straight down to levels 2, 1 or 0', 2 for 'directly across the gap between levels 3 and 4', or 3 for both:" | tr -d ' .')
ok=0
case "$a1" in
  01222|01223|01232|01233) echo "Question 1 correct." ;;
  *) echo "Question 1 not quite: levels describe what a system does. Which container runs the logic, and which one shows the plant?"; ok=1 ;;
esac
[ "$a2" = "$subnet" ] && echo "Question 2 correct: $subnet." \
  || { echo "Question 2 not quite: look at the address list in the terminal's welcome text, or at ip -4 addr show eth0, and write the network with its prefix, for example 10.0.0.0/8."; ok=1; }
case "$a3" in
  3) echo "Question 3 correct: both parts." ;;
  1|2) echo "Question 3 not quite: did anything stand between level 4 and level 3 on the way?"; ok=1 ;;
  *) echo "Question 3 not quite: type 1, 2 or 3."; ok=1 ;;
esac
if [ "$ok" -eq 0 ]; then
  echo "All three are right."
  echo "Flag (M06-E03): $FLAG"
fi
exit "$ok"
