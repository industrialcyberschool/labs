#!/usr/bin/env bash
# Lab check for M04-E07 (the module challenge): five questions on captures/plant-challenge.pcap, a recording of the
# course plant in which one extra client has a short, irregular, read-only Modbus session with the PLC. ./lab check runs
# the containment check first: question 5 needs the running lab.
#   1  how many hosts talk to the PLC                     exact
#   2  which host is not one of the cyclic clients         its IP address (or the last part, .10), or its container name
#   3  the HMI's polling period                            0.9 to 1.1 s (E07 lab_claims; 900-1100 gets a hint on units)
#   4  when the extra client talked, in seconds since the start of the capture, ±1 s of its session; and the number
#      of its requests that carry data (exact)
#   5  a capture filter that records only the frames to or from its address: the filter runs with tcpdump -r inside the
#      attacker container (no tcpdump needed on this computer), as one argument after --, never through sh -c or eval;
#      it passes if it selects exactly the frames of "host <ip>" (with ARP) or of "ip host <ip>" (without ARP). Both
#      reference sets are computed live from the file with the same command, so they follow the file.
# Then it prints the module's flag (a self-check, not a secret: it is in this file, like every flag of the course).
# The file's addresses are the recording's (172.18.0.x), whatever addresses a test lab uses.
set -u
HERE="$(cd "$(dirname "$0")/.." && pwd)"
. "$HERE/checks/plc_lib.sh"   # plc_hash
PROJ="${ICS_PROJECT:-ics-lab}"
CAP="$HERE/captures/plant-challenge.pcap"
FLAG="ICS{m04-baseline-d21588aa2e0a}"   # new for M04; owner to confirm (E07 release condition "the flag is set")
# Filled in from the recording of 2026-12-28 (tshark 4.6.9 and Wireshark 4.4.19 agree: -z conv,ip; the extra client's frames and requests).
PINNED=0014dd64191c5faf3a3dfae4cbe8e9f9234e8c44a2802bfb0b036d122451133a      # SHA-256 of captures/plant-challenge.pcap
HOSTS=3       # hosts that talk to the PLC (planned: FUXA .4, the OPC UA gateway .5, the extra client: 3)
EXTRA_IP=172.18.0.10    # the extra client's address (planned: the engineering workstation, 172.18.0.10)
EXTRA_NAME=engineeringws  # its container name (planned: engineeringws)
T_FIRST=47.3     # seconds since the start of the capture: the extra client's first frame of its session
T_LAST=54.7      # and its last frame
REQS=8        # its requests that carry data (to port 502, TCP length above zero)
for v in "$PINNED" "$HOSTS" "$EXTRA_IP" "$EXTRA_NAME" "$T_FIRST" "$T_LAST" "$REQS"; do
  [ "$v" != TODO ] || { echo "This check is not ready yet: its answers come from captures/plant-challenge.pcap, which is not published yet."; exit 1; }
done
[ -f "$CAP" ] || { echo "captures/plant-challenge.pcap is missing. Update your labs folder as README.md describes (Updating the labs folder)."; exit 1; }
[ "$(plc_hash "$CAP")" = "$PINNED" ] || { echo "captures/plant-challenge.pcap is not the course file (an older or changed copy). Update your labs folder, or run git restore captures/plant-challenge.pcap in it."; exit 1; }
sh_id=$(docker ps -q --filter label=com.docker.compose.project="$PROJ" --filter label=com.docker.compose.service=attack-shell | head -n1)
[ -n "$sh_id" ] || { echo "The attacker container is not running. Run ./lab status, and ./lab reset if needed."; exit 1; }

# frames FILTER: tcpdump's view of every frame the filter selects (time stamp and all bytes), from the challenge file
frames() { docker exec -i "$sh_id" tcpdump -r - -nn -tt -xx -- "$1" < "$CAP" 2>/dev/null; }
count() { grep -cE '^[0-9]+\.[0-9]+ ' || true; }
sum() { if command -v sha256sum >/dev/null 2>&1; then sha256sum | cut -d' ' -f1; else shasum -a 256 | cut -d' ' -f1; fi; }
ref_all=$(frames "host $EXTRA_IP") && ref_ip=$(frames "ip host $EXTRA_IP") \
  || { echo "tcpdump in the attacker container could not read the challenge file. Run ./lab status, then this check again."; exit 1; }
n_all=$(printf '%s\n' "$ref_all" | count); n_ip=$(printf '%s\n' "$ref_ip" | count)
[ "$n_ip" -gt 0 ] 2>/dev/null || { echo "The challenge file holds no frame of the extra client. Run git restore captures/plant-challenge.pcap in the labs folder."; exit 1; }
h_all=$(printf '%s\n' "$ref_all" | sum); h_ip=$(printf '%s\n' "$ref_ip" | sum)

echo
echo "Five questions on plant-challenge.pcap. Type only what each question asks for."
num() { printf '%s' "$1" | tr ',' '.' | grep -oE '[0-9]+(\.[0-9]+)?' | head -n1; }
ask() { printf '%s ' "$1" >&2; read -r a || a=""; printf '%s' "$a"; }
between() { [ -n "$1" ] && awk -v v="$1" -v lo="$2" -v hi="$3" 'BEGIN { exit !(v >= lo && v <= hi) }'; }
a1=$(num "$(ask "Question 1: how many hosts talk to the PLC?")")
a2=$(ask "Question 2: which host is not one of the cyclic clients? Type its IP address:" | tr -d ' ' | tr 'A-Z' 'a-z')
a3=$(num "$(ask "Question 3: what is the HMI's polling period, in seconds?")")
a4t=$(num "$(ask "Question 4a: when did the extra client talk, in seconds since the start of the capture?")")
a4n=$(num "$(ask "Question 4b: how many requests with data did it send?")")
a5=$(ask "Question 5: which capture filter records only the frames to or from its address?")
ok=0
[ -n "$a1" ] && [ "$a1" = "$HOSTS" ] && echo "Question 1 correct." \
  || { echo "Question 1 not quite: Statistics > Conversations, IPv4 tab: count the hosts in the rows with the PLC (172.18.0.3)."; ok=1; }
case "$a2" in "$EXTRA_IP"|".${EXTRA_IP##*.}"|"${EXTRA_IP##*.}"|"$EXTRA_NAME") echo "Question 2 correct." ;;
  *) echo "Question 2 not quite: the cyclic clients are the HMI and the OPC UA gateway. Which other address has a row with the PLC?"; ok=1 ;; esac
if between "$a3" 0.9 1.1; then echo "Question 3 correct: about one second."
elif between "$a3" 900 1100; then echo "Question 3 not quite: that looks like milliseconds. Type the period in seconds."; ok=1
else echo "Question 3 not quite: filter the HMI's requests with data, set the time display to Seconds Since Previous Displayed Packet, and add the short and the long gap."; ok=1; fi
if between "$a4t" "$(awk -v t="$T_FIRST" 'BEGIN { print t - 1 }')" "$(awk -v t="$T_LAST" 'BEGIN { print t + 1 }')"; then
  echo "Question 4a correct."
else
  echo "Question 4a not quite: set the time display back to Seconds Since Beginning of Capture, filter the extra client's address, and read the Time column."; ok=1
fi
[ -n "$a4n" ] && [ "$a4n" = "$REQS" ] && echo "Question 4b correct." \
  || { echo "Question 4b not quite: count only its frames to port 502 with a TCP length above zero (the filter from the first capture episode, with its address)."; ok=1; }
# question 5: the learner's filter, run over the file; only characters that capture filters use
if [ -z "$(printf '%s' "$a5" | tr -d ' ')" ]; then
  echo "Question 5 not quite: type a capture filter (BPF), for example the kind you used with ./lab capture."; ok=1
elif printf '%s' "$a5" | grep -q '[^][A-Za-z0-9 .:/()!&|=<>-]' || [ "${#a5}" -gt 200 ]; then
  echo "Question 5 not quite: the filter has a character that capture filters do not use. Write it as you would for ./lab capture."; ok=1
elif ! mine=$(frames "$a5"); then
  echo "Question 5 not quite: tcpdump does not understand this filter. Capture filters use words such as host, ip, tcp, port and not, for example host 172.18.0.3."; ok=1
else
  n=$(printf '%s\n' "$mine" | count); h=$(printf '%s\n' "$mine" | sum)
  if [ "$h" = "$h_all" ] || [ "$h" = "$h_ip" ]; then
    echo "Question 5 correct: your filter selects exactly the frames to or from the extra client ($n frames)."
  elif [ "$n" -eq 0 ]; then
    echo "Question 5 not quite: your filter selects no frame of the file."; ok=1
  elif [ "$n" -eq "$n_ip" ] || [ "$n" -eq "$n_all" ]; then
    echo "Question 5 not quite: your filter selects as many frames as the right set, but not the same frames. Filter by the extra client's address alone."; ok=1
  else
    echo "Question 5 not quite: your filter selects $n frames; the right set has $n_ip (or $n_all with the client's ARP frames). Filter by its address alone."; ok=1
  fi
fi
if [ "$ok" -eq 0 ]; then
  echo "The challenge is passed."
  echo "Module flag (M04): $FLAG"
fi
exit "$ok"
