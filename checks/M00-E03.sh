#!/usr/bin/env bash
# Lab check for M00-E03 (Docker): trace the HMI from the browser to its container. Two questions, answers from the
# running lab: the port the proxy (ui) listens on inside for the HMI, and the container that serves the HMI page.
set -u
PROJ="${ICS_PROJECT:-ics-lab}"
ui=$(docker ps --filter label=com.docker.compose.project="$PROJ" --filter label=com.docker.compose.service=ui --format '{{.Ports}}' | head -n1)
[ -n "$ui" ] || { echo "The proxy container (ui) is not running. Run ./lab status, and ./lab reset if needed."; exit 1; }
# The proxy's inside port for the HMI is fixed in compose.yml (127.0.0.1:${LAB_PORT_HMI:-1881}:10002). The port on
# 127.0.0.1 is read from the running proxy, so a lab started with LAB_PORT_HMI=… is checked right without that variable.
inside=$(sed -n 's/.*\${LAB_PORT_HMI:-[0-9]*}:\([0-9]*\).*/\1/p' "$(dirname "$0")/../compose.yml" | head -n1)
want="${inside:-10002}"
hmi=$(printf '%s' "$ui" | tr ',' '\n' | sed -n "s/.*127\.0\.0\.1:\([0-9]*\)->$want\/tcp.*/\1/p" | head -n1)
[ -n "$hmi" ] || { echo "The proxy publishes no HMI port. Run ./lab status, and ./lab reset if needed."; exit 1; }
echo
echo "Your browser opens the HMI at http://127.0.0.1:$hmi. Use docker ps to answer."
printf 'Question 1: which port does the proxy container (ui) listen on inside, for the HMI? Type the number: '
read -r a1 || a1=""; a1=$(printf '%s' "$a1" | tr -d ' ')
printf 'Question 2: which container serves the HMI page itself? Type its name: '
read -r a2 || a2=""; a2=$(printf '%s' "$a2" | tr -d ' ' | tr 'A-Z' 'a-z')
ok=0
if [ "$a1" = "$want" ]; then echo "Question 1 correct: 127.0.0.1:$hmi on your computer goes to port $want of the proxy."
else echo "Question 1 not quite: in docker ps, find the ui line and the part 127.0.0.1:$hmi->…/tcp. The number after the arrow is the answer."; ok=1; fi
case "$a2" in
  fuxa|"$PROJ"-fuxa-1) echo "Question 2 correct: the proxy forwards to fuxa, the HMI software." ;;
  *) echo "Question 2 not quite: the proxy forwards the page inside the lab network to the HMI's container. Its name is not hmi; look for the HMI software in docker ps."; ok=1 ;;
esac
[ "$ok" -eq 0 ] && echo "The Docker check is passed."
exit "$ok"
