#!/usr/bin/env bash
# lab-check: file-only
# Lab check for M04-E02 (the first plant capture): four counts from captures/plant-normal.pcap, found with display
# filters in Wireshark. It reads nothing from the lab and changes nothing in it, so it runs with the lab stopped: the
# line "# lab-check: file-only" above makes ./lab check skip the containment step (G3 review, red team M3).
# The answers are the counts in the published recording. They are fixed here when the file is recorded (lab build),
# with the pinned Wireshark or tshark, and the file's SHA-256 is pinned so that an old or changed file is caught:
#   1  tshark -r captures/plant-normal.pcap -Y 'ip.src == 172.18.0.4 && tcp.dstport == 502 && tcp.len > 0' | wc -l
#   2  tshark -r captures/plant-normal.pcap -Y 'modbus && ip.dst == 172.18.0.5' | wc -l
#   3  tshark -r captures/plant-normal.pcap -Y 'ip.addr == 172.18.0.5 && ip.addr == 172.18.0.3' | wc -l
#      (the same as the frame count of the 172.18.0.3 <-> 172.18.0.5 row in Statistics > Conversations > IPv4)
#   4  tshark -r captures/plant-normal.pcap -Y 'arp' | wc -l    (must be above zero: E02 lab_claims)
# The file's addresses are the recording's (172.18.0.x), whatever addresses a test lab uses.
set -u
HERE="$(cd "$(dirname "$0")/.." && pwd)"
CAP="$HERE/captures/plant-normal.pcap"
# Filled in from the recording of 2026-12-28 (tshark 4.6.9 and Wireshark 4.4.19 agree on the counts below).
PINNED=9793da4047ea5104def2e594a2a6f642e8b992b44bae784ff7eb754d70006b77   # SHA-256 of captures/plant-normal.pcap
A1=246       # requests with data from the HMI to port 502
A2=360       # Modbus responses to the gateway
A3=122       # frames without TCP data from the gateway to the PLC (the take ws-conv shows the 844 of both directions)
A4=10       # ARP frames
. "$HERE/checks/plc_lib.sh"   # plc_hash only (no Docker needed)
for v in "$PINNED" "$A1" "$A2" "$A3" "$A4"; do
  [ "$v" != TODO ] || { echo "This check is not ready yet: its answers come from captures/plant-normal.pcap, which is not published yet."; exit 1; }
done
[ -f "$CAP" ] || { echo "captures/plant-normal.pcap is missing. Update your labs folder as README.md describes (Updating the labs folder)."; exit 1; }
[ "$(plc_hash "$CAP")" = "$PINNED" ] || { echo "captures/plant-normal.pcap is not the course file (an older or changed copy). Update your labs folder, or run git restore captures/plant-normal.pcap in it."; exit 1; }
echo
echo "This check compares your counts with the counts in plant-normal.pcap. It reads nothing from the lab."
echo "Type only the number for each question. Wireshark shows the count of the displayed frames in its status bar."
num() { printf '%s' "$1" | tr -d ' ,.' | grep -oE '[0-9]+' | head -n1; }
ask() { printf '%s ' "$1" >&2; read -r a || a=""; num "$a"; }
a1=$(ask "Question 1: how many requests with data does the HMI send to port 502?")
a2=$(ask "Question 2: how many Modbus responses go to the gateway?")
a3=$(ask "Question 3: how many frames without data does the gateway send to the PLC?")
a4=$(ask "Question 4: how many ARP frames are in the file?")
ok=0
[ "$a1" = "$A1" ] && echo "Question 1 correct." \
  || { echo "Question 1 not quite: the HMI must be the source, port 502 the destination port, and the TCP length above zero (no bare acknowledgements). Join the three with &&."; ok=1; }
[ "$a2" = "$A2" ] && echo "Question 2 correct." \
  || { echo "Question 2 not quite: start with modbus, and add the gateway as the destination with ip.dst. Responses come from the PLC, so the gateway is their destination."; ok=1; }
if [ "$a3" = "$A3" ]; then echo "Question 3 correct."
elif [ "$a3" = 124 ]; then echo "Question 3 not quite: that counts both directions. Use ip.src for the gateway and ip.dst for the PLC."; ok=1
elif [ "$a3" = 362 ]; then echo "Question 3 not quite: those are all of the gateway's frames to the PLC. Add tcp.len == 0, so that only the frames without data are left."; ok=1
else echo "Question 3 not quite: join three parts with &&: ip.src for the gateway, ip.dst for the PLC, and tcp.len == 0 for no data."; ok=1; fi
[ "$a4" = "$A4" ] && echo "Question 4 correct." \
  || { echo "Question 4 not quite: type the protocol's name, arp, in lower case into the filter bar, and read the Displayed count in the status bar."; ok=1; }
[ "$ok" -eq 0 ] && echo "The first capture check is passed."
exit "$ok"
