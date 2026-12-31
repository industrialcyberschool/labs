#!/usr/bin/env bash
# Lab check for M05-E06 (the server's certificate): the learner ran python3 /course/tools/opcua_cert.py in the attacker
# terminal. This check runs the same tool in the attacker container (read-only GetEndpoints, no session) and compares
# three answers with the running certificate: self-signed yes or no, the first eight hex digits of its SHA-256
# fingerprint, and the year of its valid-until date. The certificate is made when the OPC UA container is created (and
# renewed at start when out of range), so the fingerprint differs from lab to lab and the video cannot give it.
# ./lab check runs the containment check first.
set -u
PROJ="${ICS_PROJECT:-ics-lab}"; PRE="${ICS_PREFIX:-172.18.0}"   # tests move the lab to other addresses
sh_id=$(docker ps -q --filter label=com.docker.compose.project="$PROJ" --filter label=com.docker.compose.service=attack-shell | head -n1)
[ -n "$sh_id" ] || { echo "The attacker container is not running. Run ./lab status, and ./lab reset if needed."; exit 1; }
live=$(docker exec "$sh_id" python3 /course/tools/opcua_cert.py --check --host "$PRE.5" 2>/dev/null | tail -n1)
case "$live" in
  "self_signed="*" fingerprint="*" until="*) ;;
  *) echo "The check could not read the OPC UA server's certificate. Run ./lab status, wait a minute if the lab just started, then run this check again."; exit 1 ;;
esac
ss="${live#self_signed=}"; ss="${ss%% *}"
fp="${live#* fingerprint=}"; fp="${fp%% *}"
yr="${live##* until=}"
echo
echo "Use the output of python3 /course/tools/opcua_cert.py in the attacker terminal."
ask() { printf '%s ' "$1" >&2; read -r a || a=""; printf '%s' "$a"; }
a1=$(ask "Question 1: is the server's certificate self-signed? Type yes or no:" | tr -d ' ' | tr 'A-Z' 'a-z')
a2=$(ask "Question 2: what are the first eight hex digits of its SHA-256 fingerprint?" | tr -d ' :' | tr 'A-F' 'a-f')
a3=$(ask "Question 3: in which year does it stop being valid?" | grep -oE '[0-9]{4}' | head -n1)
case "$a1" in y|yes|j|ja) a1=yes ;; n|no|nein) a1=no ;; esac
ok=0
[ "$a1" = "$ss" ] && echo "Question 1 correct." \
  || { echo "Question 1 not quite: compare the name line with the issuer line, and read the line signed by its own key."; ok=1; }
if [ "${a2:0:8}" = "${fp:0:8}" ] && [ "${#a2}" -ge 8 ]; then
  echo "Question 2 correct: your server's own fingerprint; nobody else's lab has the same one."
else
  echo "Question 2 not quite: take the first group of eight digits on the fingerprint line, from the left. Your fingerprint is not the one in the video."; ok=1
fi
[ -n "$a3" ] && [ "$a3" = "$yr" ] && echo "Question 3 correct." \
  || { echo "Question 3 not quite: read the year on the valid until line (not valid from)."; ok=1; }
[ "$ok" -eq 0 ] && echo "The certificate check is passed."
exit "$ok"
