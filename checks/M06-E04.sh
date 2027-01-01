#!/usr/bin/env bash
# Lab check for M06-E04 (the plant's data flows): three questions on captures/plant-normal.pcap, two minutes of normal
# operation recorded in the contained lab.
#   1  how many hosts send requests to the PLC's port 502 in the recording: distinct sources of frames with data to
#      TCP port 502, computed from the file (2: the HMI and the OPC UA gateway)
#   2  the TCP port on the OPC UA gateway's own side of its conversation with the PLC: computed from the file (the
#      gateway keeps one connection open; if the file held more than one, any of its client ports would count)
#   3  where a level-3 historian would get the plant values without talking Modbus to the PLC: the OPC UA gateway,
#      port 4840 (opcua 4840 or 172.18.0.5 4840)
# The file is read with tcpdump -r inside the attacker container (no tcpdump needed on this computer), as M04-E07 does.
# ./lab check runs the containment check first. This check writes nothing.
# Then it prints the flag (a self-check, not a secret: it is in this file, like every flag of the course).
# The file's addresses are the recording's (172.18.0.x), whatever addresses a test lab uses.
set -u
HERE="$(cd "$(dirname "$0")/.." && pwd)"
. "$HERE/checks/plc_lib.sh"   # plc_hash
PROJ="${ICS_PROJECT:-ics-lab}"
CAP="$HERE/captures/plant-normal.pcap"
FLAG="ICS{m06-flows}"   # M06 (owner 2027-01-01: flags are simple)
PINNED=9793da4047ea5104def2e594a2a6f642e8b992b44bae784ff7eb754d70006b77   # SHA-256 of captures/plant-normal.pcap (M04)
PLC=172.18.0.3; GW=172.18.0.5
[ -f "$CAP" ] || { echo "captures/plant-normal.pcap is missing. Update your labs folder as README.md describes (Updating the labs folder)."; exit 1; }
[ "$(plc_hash "$CAP")" = "$PINNED" ] || { echo "captures/plant-normal.pcap is not the course file (an older or changed copy). Update your labs folder, or run git restore captures/plant-normal.pcap in it."; exit 1; }
sh_id=$(docker ps -q --filter label=com.docker.compose.project="$PROJ" --filter label=com.docker.compose.service=attack-shell | head -n1)
[ -n "$sh_id" ] || { echo "The attacker container is not running. Run ./lab status, and ./lab reset if needed."; exit 1; }

# frames to the PLC's port 502 that carry data, one line each: "source-address source-port"
req=$(docker exec -i "$sh_id" tcpdump -r - -nn -q -- "tcp and dst host $PLC and dst port 502" < "$CAP" 2>/dev/null \
      | awk '{ for (i = 1; i < NF; i++) if ($i == "IP" ) { src = $(i+1); break }
               n = $NF + 0; if (n > 0) { p = src; sub(/\.[0-9]+$/, "", p); q = src; sub(/.*\./, "", q); print p, q } }') \
  || { echo "tcpdump in the attacker container could not read the file. Run ./lab status, then this check again."; exit 1; }
[ -n "$req" ] || { echo "The file holds no request to the PLC. Run git restore captures/plant-normal.pcap in the labs folder."; exit 1; }
hosts=$(printf '%s\n' "$req" | cut -d' ' -f1 | sort -u | wc -l | tr -d ' ')
gw_ports=$(printf '%s\n' "$req" | awk -v g="$GW" '$1 == g { print $2 }' | sort -u)
[ -n "$gw_ports" ] || { echo "The file holds no request from the OPC UA gateway. Run git restore captures/plant-normal.pcap in the labs folder."; exit 1; }

echo
echo "Three questions on plant-normal.pcap. Type only what each question asks for."
ask() { printf '%s ' "$1" >&2; read -r a || a=""; printf '%s' "$a"; }
a1=$(ask "Question 1: how many hosts send requests to the PLC's port 502 in the recording? Type a number:" | grep -oE '[0-9]+' | head -n1)
a2=$(ask "Question 2: in the recording, which TCP port is on the OPC UA gateway's own side of its conversation with the PLC? Type the number:" | grep -oE '[0-9]+' | head -n1)
a3=$(ask "Question 3: a historian on level 3 should get the plant values without talking Modbus to the PLC. Which lab container would it connect to, and on which port? Type the container name or its address, a space, and the port:" \
     | tr 'A-Z' 'a-z' | tr -s ' ' | sed 's/^ //; s/ $//; s/:/ /')
ok=0
[ -n "$a1" ] && [ "$a1" = "$hosts" ] && echo "Question 1 correct: $hosts hosts." \
  || { echo "Question 1 not quite: Statistics > Conversations, TCP tab: count the different addresses in the rows with port 502 on the PLC's side."; ok=1; }
if [ -n "$a2" ] && printf '%s\n' "$gw_ports" | grep -qx "$a2"; then echo "Question 2 correct."
elif [ "$a2" = 502 ]; then echo "Question 2 not quite: 502 is the PLC's side. Which port is on the gateway's side of the same row?"; ok=1
else echo "Question 2 not quite: in the TCP tab, find the row of the OPC UA gateway ($GW) with the PLC, and read the port next to the gateway's address."; ok=1; fi
case "$a3" in
  "opcua 4840"|"$GW 4840"|"opc ua gateway 4840"|"opcua-gateway 4840") echo "Question 3 correct: the OPC UA gateway, port 4840." ;;
  "opcua "*|"$GW "*) echo "Question 3 not quite: the container is right. Which port does the OPC UA gateway serve? The address list names it."; ok=1 ;;
  *) echo "Question 3 not quite: which lab container already reads the PLC and offers the values on a protocol of its own?"; ok=1 ;;
esac
if [ "$ok" -eq 0 ]; then
  echo "All three are right."
  echo "Flag (M06-E04): $FLAG"
fi
exit "$ok"
