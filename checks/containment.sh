#!/usr/bin/env bash
# Is the learner lab healthy and contained? Run by ./lab up, ./lab check and every episode check. It fails closed:
# anything it cannot verify counts as a failure.
# Contained means:
#   - the lab network is internal and the computer has no address on it (no route out, no way to this computer);
#   - every container is only on the lab network (the web proxy also on its own network), not on the host network,
#     not privileged, without the Docker socket, host PID or IPC, devices or SYS_ADMIN; no IPv6;
#   - only the web proxy publishes ports, and only on 127.0.0.1; nothing in the lab can reach the proxy;
#   - from inside the lab, the internet, public DNS, this computer and the proxy network are unreachable;
#   - and the plant runs.
set -u
PROJ="${ICS_PROJECT:-ics-lab}"; PRE="${ICS_PREFIX:-172.18.0}"; UIPRE="${ICS_UI_PREFIX:-172.19.250}"   # tests move the lab to other addresses
LABNET="${PROJ}_virt-cybics"; UINET="${PROJ}_ui-net"
fail=0
ok()  { printf '  ok    %s\n' "$1"; }
bad() { printf '  FAIL  %s\n' "$1"; fail=1; }
ctr() { docker ps -q --filter label=com.docker.compose.project="$PROJ" --filter label=com.docker.compose.service="$1" | head -n1; }
sorted() { tr ' ' '\n' | grep -v '^$' | sort | tr '\n' ' '; }

ids=$(docker ps -q --filter label=com.docker.compose.project="$PROJ")
[ -n "$ids" ] || { echo "The lab is not running. Start it with ./lab up"; exit 2; }

echo "Checking the lab"
# networks
[ "$(docker network inspect -f '{{.Internal}}' "$LABNET" 2>/dev/null)" = true ] && ok "the lab network has no route out" || bad "the lab network is NOT internal"
[ "$(docker network inspect -f '{{index .Options "com.docker.network.bridge.inhibit_ipv4"}}' "$LABNET" 2>/dev/null)" = true ] \
  && ok "this computer has no address on the lab network" || bad "this computer has an address on the lab network"
[ "$(docker network inspect -f '{{index .Options "com.docker.network.bridge.enable_ip_masquerade"}}' "$UINET" 2>/dev/null)" = false ] \
  && ok "the web proxy's network has no NAT" || bad "the web proxy's network has NAT, or is missing"
for n in "$LABNET" "$UINET"; do
  [ "$(docker network inspect -f '{{.EnableIPv6}}' "$n" 2>/dev/null)" = false ] || bad "$n has IPv6 on, or is missing"
done

# containers
n=0; before=$fail; fail=0
for id in $ids; do
  name=$(docker inspect -f '{{.Name}}' "$id" | sed 's#^/##')
  svc=$(docker inspect -f '{{index .Config.Labels "com.docker.compose.service"}}' "$id")
  mode=$(docker inspect -f '{{.HostConfig.NetworkMode}}' "$id")
  nets=$(docker inspect -f '{{range $k, $v := .NetworkSettings.Networks}}{{$k}} {{end}}' "$id")
  case "$mode" in
    host) bad "$name uses the host network" ;;
    container:*) ;;   # shares another lab container's network stack (attack-machine → attack-shell)
    *) want="$LABNET"; [ "$svc" = ui ] && want="$LABNET $UINET"
       [ "$(echo "$nets" | sorted)" = "$(echo "$want" | sorted)" ] || bad "$name is on other networks: $nets" ;;
  esac
  [ "$(docker inspect -f '{{.HostConfig.Privileged}}' "$id")" = false ] || bad "$name is privileged"
  [ "$(docker inspect -f '{{.HostConfig.PidMode}}{{.HostConfig.IpcMode}}' "$id" | grep -c host)" = 0 ] || bad "$name shares the host's PID or IPC namespace"
  [ "$(docker inspect -f '{{len .HostConfig.Devices}}' "$id")" = 0 ] || bad "$name has host devices"
  case "$(docker inspect -f '{{.HostConfig.CapAdd}}' "$id")" in *SYS_ADMIN*|*ALL*) bad "$name has SYS_ADMIN or all capabilities" ;; esac
  docker inspect -f '{{range .Mounts}}{{.Source}} {{end}}' "$id" | grep -q docker.sock && bad "$name mounts the Docker socket"
  # bind mounts from this computer: only the proxy's config and the course scripts, both read only (M00-E07/E08)
  binds=$(docker inspect -f '{{range .Mounts}}{{if eq .Type "bind"}}{{.Destination}}={{.RW}} {{end}}{{end}}' "$id")
  case "$svc" in
    ui) want="/etc/nginx/nginx.conf=false " ;;
    attack-shell) want="/course/tools=false " ;;
    *) want="" ;;
  esac
  # the course motd (read only) on top of the tools; a lab started before the motd existed has the tools only
  [ "$svc" = attack-shell ] && [ "$binds" = "/course/tools=false /etc/motd=false " ] && want="$binds"
  [ "$svc" = attack-shell ] && [ "$binds" = "/etc/motd=false /course/tools=false " ] && want="$binds"
  [ "$binds" = "$want" ] || bad "$name has bind mounts from this computer other than expected: ${binds:-none}"
  if [ "$svc" = attack-shell ]; then
    src=$(docker inspect -f '{{range .Mounts}}{{if eq .Destination "/course/tools"}}{{.Source}}{{end}}{{end}}' "$id")
    tools="$(cd "$(dirname "$0")/.." && pwd)/tools"
    if [ "$src" != "$tools" ]; then   # another copy of this launcher (e.g. a recording box) started the lab: compare the files
      here=$(cd "$tools" && ls | sort | xargs cat | sha256sum)
      there=$(docker exec "$id" sh -c 'cd /course/tools && ls | sort | xargs cat | sha256sum' 2>/dev/null)
      [ -n "$there" ] && [ "$here" = "$there" ] || bad "the attacker container mounts $src, not the lab's tools folder"
    fi
  fi
  pub=$(docker inspect -f '{{range $p, $b := .NetworkSettings.Ports}}{{range $b}}[{{.HostIp}}] {{end}}{{end}}' "$id")
  if [ "$svc" = ui ]; then
    [ -n "$pub" ] || bad "the web proxy publishes no ports"
    for ip in $pub; do [ "$ip" = "[127.0.0.1]" ] || bad "the web proxy publishes on ${ip}, not only on 127.0.0.1"; done
  else
    [ -z "$pub" ] || bad "$name publishes ports"
  fi
  n=$((n + 1))
done
[ $fail = 0 ] && ok "$n containers: lab network only, nothing privileged, no Docker socket; web pages on 127.0.0.1 only"
[ $before = 1 ] && fail=1

# probes from inside the lab: each starts with a positive control using the same tool, so a broken probe cannot pass
sh_id=$(ctr attack-shell); ui_id=$(ctr ui)
[ -n "$sh_id" ] || bad "the attacker container is not running"
[ -n "$ui_id" ] || bad "the web proxy is not running"
if [ -n "$sh_id" ]; then
  if docker exec "$sh_id" bash -c "timeout 3 bash -c 'echo > /dev/tcp/$PRE.3/502'" 2>/dev/null; then
    reach=$(docker exec "$sh_id" bash -c '
      for t in 1.1.1.1/443 8.8.8.8/53 '"$PRE"'.1/22 '"$PRE"'.1/80 '"$PRE"'.1/443 '"$UIPRE"'.1/22 '"$UIPRE"'.1/80 '"$UIPRE"'.2/10002 '"$PRE"'.250/10002; do
        timeout 2 bash -c "echo > /dev/tcp/${t%/*}/${t#*/}" 2>/dev/null && printf "%s " "$t"
      done
      timeout 3 getent hosts example.com >/dev/null 2>&1 && printf "public-DNS "
      if h=$(timeout 3 getent hosts host.docker.internal 2>/dev/null); then
        for p in 22 80 443; do timeout 2 bash -c "echo > /dev/tcp/${h%% *}/$p" 2>/dev/null && printf "host.docker.internal/%s " "$p"; done
      fi; true' 2>/dev/null)
    [ -z "$reach" ] && ok "from the lab: no internet, no public DNS, not this computer, not the web proxy" || bad "the lab reaches: $reach"
  else
    bad "the probe in the attacker container does not work (it cannot even reach the PLC). If you stopped the PLC on the OpenPLC dashboard, press Start PLC and run the check again"
  fi
fi
if [ -n "$ui_id" ]; then
  if docker exec "$ui_id" sh -c "wget -q -T3 -O /dev/null http://$PRE.4:1881/" 2>/dev/null; then
    out=$(docker exec "$ui_id" sh -c 'wget -q -T3 -O /dev/null http://1.1.1.1 >/dev/null 2>&1 && echo HTTP; nslookup -timeout=2 example.com >/dev/null 2>&1 && echo DNS; true' 2>/dev/null)
    [ -z "$out" ] && ok "the web proxy cannot reach the internet" || bad "the web proxy reaches the internet: $out"
  else
    bad "the probe in the web proxy does not work (it cannot even reach the HMI)"
  fi
fi

# the plant runs: the storage tank holds gas or a pressure moves (all zero and still = the simulation is stopped)
vals=""
[ -n "$sh_id" ] && vals=$(docker exec "$sh_id" python3 -c '
import time
from pymodbus.client import ModbusTcpClient
c = ModbusTcpClient("'"$PRE"'.3", port=502); c.connect(); v = []
for _ in range(3):
    r = c.read_holding_registers(1124, count=3); v.append((r.registers[0], r.registers[2])); time.sleep(1.5)
print(" ".join(f"{h}" for g, h in v) if any(g or h for g, h in v) or len(set(v)) > 1 else "")' 2>/dev/null)
[ -n "$vals" ] && ok "the plant runs (high-pressure tank over 3 s: $vals bar)" || bad "the PLC does not answer inside the lab, or the plant is not running"

# The probes above made the attacker terminal look up the PLC (and fail to find 172.18.0.1). Its neighbour list is a
# lesson in the networking module, so the check leaves no entries of its own behind (M04 G3 r2, red team M1).
[ -n "$sh_id" ] && docker exec "$sh_id" ip neigh flush all >/dev/null 2>&1 || true

if [ $fail = 0 ]; then echo "The lab is healthy and contained."; else echo "The lab is NOT contained or not healthy. Run ./lab down, then ./lab up, and see README.md."; fi
exit $fail
