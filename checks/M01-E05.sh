#!/usr/bin/env bash
# Lab check for M01-E05 (lab quick start): read the high-pressure tank on the HMI. ./lab check runs the containment
# check first. This script asks for the value the learner reads on the HMI and, while the question is open, samples
# the live value from the PLC (holding register 1126) every half second. A reading within 3 bar of what the PLC held
# during that time counts: the HMI polls every second and the pressure moves about one bar per second.
# The flag is printed only on a match. It is a self-check, not a secret: it is in this file, like every flag of the
# course (no credential is at stake).
set -u
PROJ="${ICS_PROJECT:-ics-lab}"; PRE="${ICS_PREFIX:-172.18.0}"   # tests move the lab to other addresses
sh_id=$(docker ps -q --filter label=com.docker.compose.project="$PROJ" --filter label=com.docker.compose.service=attack-shell | head -n1)
[ -n "$sh_id" ] || { echo "The attacker container is not running. Run ./lab status, and ./lab reset if needed."; exit 1; }
tmp=$(mktemp); sampler=""
# killing docker exec does not stop the sampler inside the container, so it also stops when a stop file appears
stop="/tmp/m01-e05-$$-$RANDOM.stop"
stop_sampler() { docker exec "$sh_id" touch "$stop" 2>/dev/null; [ -n "$sampler" ] && kill $sampler 2>/dev/null; wait $sampler 2>/dev/null; sampler=""; }
trap 'stop_sampler; rm -f "$tmp"' EXIT
docker exec "$sh_id" python3 -u -c '
import os, time
from pymodbus.client import ModbusTcpClient
c = ModbusTcpClient("'"$PRE"'.3", port=502); c.connect()
for _ in range(1200):
    if os.path.exists("'"$stop"'"):
        os.remove("'"$stop"'"); break
    print(c.read_holding_registers(1124, count=3).registers[2], flush=True); time.sleep(0.5)
c.close()' > "$tmp" 2>/dev/null &
sampler=$!
echo
echo "Open the HMI at http://127.0.0.1:${LAB_PORT_HMI:-1881} and find the high-pressure tank (HPT)."
printf 'What pressure does the HMI show for the high-pressure tank right now? Type the number: '
read -r ans || ans=""
sleep 1; stop_sampler
ans=$(printf '%s' "$ans" | tr -d ' ' | sed -e 's/[Bb][Aa][Rr]$//' -e 's/,/./')
case "$ans" in
  ''|*[!0-9.]*|*.*.*|.*) echo "Please type a number, like 72. Run ./lab check M01-E05 again."; exit 1 ;;
esac
ans=$(LC_ALL=C printf '%.0f' "$ans")   # 72.4 → 72 (C locale: a German locale would reject the point)
vals=$(grep -E '^[0-9]+$' "$tmp" | tr '\n' ' ')
[ -n "$vals" ] || { echo "The check could not read the PLC. Run ./lab status, and ./lab reset if a container is not running."; exit 1; }
lo=$(printf '%s\n' $vals | sort -n | head -n1); hi=$(printf '%s\n' $vals | sort -n | tail -n1)
if [ "$hi" -lt 50 ]; then
  echo "The plant is still starting: the high-pressure tank is at $hi bar and filling up. Wait a minute or two, until the HMI shows the tank between 60 and 90 bar, then run ./lab check M01-E05 again."
  exit 1
fi
if [ "$ans" -ge $((lo - 3)) ] && [ "$ans" -le $((hi + 3)) ]; then
  echo "Correct: the PLC held $lo to $hi bar while you answered, and you read $ans bar on the HMI."
  echo "Lab flag 1: ICS{m01-first-reading-064712c80ab8}"
  exit 0
fi
echo "Not quite: the PLC held $lo to $hi bar while you answered, and you typed $ans."
echo "Make sure you read the high-pressure tank (HPT), not the gas storage tank (GST), and try again."
exit 1
