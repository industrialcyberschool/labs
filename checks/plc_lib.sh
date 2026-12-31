# Shared by ./lab plc-backup and the M03-E08 and M05-E03 checks (sourced, not run; ./lab check refuses the name).
# plc_pull <dest>: copy the program the course PLC runs to <dest>. It also sets PLC_ST_MTIME to the time (seconds since
# 1970, the PLC container's clock) when that program file was last written, and PLC_NOW to the container's clock at the
# pull, so that the M03-E08 check compares two times from the same clock (a host or VM clock that drifts cannot matter).
# OpenPLC v3's web UI cannot give a program back, so this is the lab's stand-in for a vendor's "upload from the
# controller". It copies the file named in OpenPLC's active_program, but only if
#   1. the runtime binary was built after that file was last written (the last compile of this file succeeded), and
#   2. the runtime process is running and was started after that build (the PLC runs what was compiled).
# compile_program.sh writes active_program before it compiles, so after a failed compile the file names the new
# program while the old binary would still run: rule 1 catches that. It trusts the PLC container to report honestly.
PROJ="${ICS_PROJECT:-ics-lab}"
PLC_DIR=/CybICS/OpenPLC_v3/webserver

plc_id() { docker ps -q --filter label=com.docker.compose.project="$PROJ" --filter label=com.docker.compose.service=openplc | head -n1; }

plc_pull() {
  local dest="$1" id out name rest; PLC_ST_MTIME=""; PLC_NOW=""
  id=$(plc_id)
  [ -n "$id" ] || { echo "The PLC container is not running. Run ./lab status, and ./lab reset if needed."; return 1; }
  out=$(docker exec "$id" sh -c '
    cd '"$PLC_DIR"' 2>/dev/null || { echo "ERR nodir"; exit 0; }
    f=$(head -n1 active_program 2>/dev/null | tr -d "\r\n ")
    case "$f" in ""|.*|*[!A-Za-z0-9_.-]*) echo "ERR name"; exit 0 ;; esac
    [ -f "st_files/$f" ] || { echo "ERR nofile"; exit 0; }
    st=$(stat -c %Y "st_files/$f"); bin=$(stat -c %Y core/openplc 2>/dev/null || echo 0)
    pid=$(ps -eo pid=,stat=,args= | awk "\$2 !~ /^Z/ && \$3 == \"./core/openplc\" {print \$1; exit}")
    [ -n "$pid" ] || { echo "ERR stopped"; exit 0; }
    hz=$(getconf CLK_TCK); boot=$(awk "/^btime/ {print \$2}" /proc/stat)
    start=$(awk -v b="$boot" -v hz="$hz" "{print int(b + \$22 / hz)}" /proc/$pid/stat)
    [ "$bin" -ge "$st" ] || { echo "ERR compile"; exit 0; }
    [ "$start" -ge "$bin" ] || { echo "ERR notstarted"; exit 0; }
    echo "OK $f $st $(date +%s)"') || { echo "Could not reach the PLC container. Run ./lab status."; return 1; }
  case "$out" in
    "OK "*) rest="${out#OK }"; name="${rest%% *}"; rest="${rest#* }"; PLC_ST_MTIME="${rest%% *}"; PLC_NOW="${rest#* }" ;;
    "ERR stopped") echo "The PLC runtime is stopped. Start it on the OpenPLC dashboard (Start PLC), then try again."; return 1 ;;
    "ERR compile") echo "The last compile of the PLC program did not finish without errors, so the PLC is not running that file. Open the OpenPLC Programs page, fix the program, and compile again."; return 1 ;;
    "ERR notstarted") echo "The program was compiled, but the runtime has not been started since. Press Start PLC on the OpenPLC dashboard, then try again."; return 1 ;;
    *) echo "The PLC does not report a program it runs ($out). Run ./lab reset to go back to the start state."; return 1 ;;
  esac
  docker cp "$id:$PLC_DIR/st_files/$name" "$dest" >/dev/null 2>&1 || { echo "Could not copy the program out of the PLC container."; return 1; }
}

plc_hash() { if command -v sha256sum >/dev/null 2>&1; then sha256sum "$1" | cut -d' ' -f1; else shasum -a 256 "$1" | cut -d' ' -f1; fi; }

# plc_running: true if the OpenPLC runtime process runs (the dashboard's "Running"); same test as plc_pull's rule 2.
plc_running() {
  local id; id=$(plc_id); [ -n "$id" ] || return 1
  [ "$(docker exec "$id" sh -c 'ps -eo stat=,args= | awk "\$1 !~ /^Z/ && \$2 == \"./core/openplc\" {n++} END {print n+0}"' 2>/dev/null)" -ge 1 ] 2>/dev/null
}
