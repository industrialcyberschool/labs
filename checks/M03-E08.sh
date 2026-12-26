#!/usr/bin/env bash
# Lab check for M03-E08 (the first change): ./lab check M03-E08 <hash>, where <hash> is the original hash from the
# learner's change page (on screen: Change record). Both stages read the program from the running PLC (plc_lib.sh), never a repository file.
# It only reads from the PLC; the one write of the episode is the learner's own, through the OpenPLC web page.
#   Stage 1: <hash> is the original program's hash, and the running program differs from the course copy
#            (practice/cybICS.st, checked against its pinned hash) only in line 47 (start below 65) and line 49 (stop
#            at 85); line 45 may stay as it is, be blank, or be a different comment: it must be one (* ... *) comment
#            with no code after it. Passing stage 1 is remembered in .run/ with the PLC container's clock (PLC_NOW).
#   Stage 2 (after stage 1 and a restore sent in after the change): the running program's hash is <hash>, and
#            its file in the PLC container was written after stage 1 passed (so it came back in after the change);
#            both times come from the container's clock. A ./lab reset does not pass stage 2 on its own: the image's
#            program file keeps the image's time (2026-10-30, checked on the test stack 2026-12-26), so stage 2 passes
#            only after a restore is sent in through Update program after the change, which writes a new file. The
#            check cannot tell where that file came from (the learner's backup and practice/cybICS.st are byte-identical);
#            it is meant to be the learner's own backup. The stage-1 mark survives ./lab reset (it is in .run/), so after
#            stage 1 a reset only means restoring the backup again; before stage 1, start again with new file names.
#            The stage-1 mark is cleared once stage 2 passes.
set -u
HERE="$(cd "$(dirname "$0")/.." && pwd)"
. "$HERE/checks/plc_lib.sh"
ORIG="$HERE/practice/cybICS.st"; MARK="$HERE/.run/M03-E08.stage1"
PINNED=da6a56bacfee2fc2506d3a57237245bfd47ea6293e61f0e5859fba7edb55329e   # CybICS v1.2.8 cybICS.st
want="${1:-}"; want=$(printf '%s' "$want" | tr 'A-F' 'a-f' | tr -d ' ')
[ -f "$ORIG" ] || { echo "practice/cybICS.st is missing. Run git restore practice/cybICS.st in the labs folder."; exit 1; }
orig=$(plc_hash "$ORIG")
[ "$orig" = "$PINNED" ] || { echo "practice/cybICS.st has been changed, so it is no longer the course copy. Run git restore practice/cybICS.st in the labs folder, then run this check again."; exit 1; }
case "$want" in
  "") echo "Give the original hash from your change page (Change record): ./lab check M03-E08 <hash>"; exit 1 ;;
  *[!0-9a-f]*) echo "A SHA-256 hash has only the digits 0-9 and the letters a-f. Copy it from your change page (Change record)."; exit 1 ;;
esac
[ "${#want}" -eq 64 ] || { echo "A SHA-256 hash has 64 characters; yours has ${#want}. Copy the whole hash from your change page (Change record)."; exit 1; }
if [ "$want" != "$orig" ]; then
  echo "This hash is not the hash of the course program (it starts with ${orig:0:8})."
  echo "If you copied it wrongly, copy the whole original hash from your change page again."
  echo "If your backup really has this hash, the PLC was already changed before your backup (perhaps in an earlier"
  echo "attempt). Note that on your change page, run ./lab reset, and start again from step 1 with new file names"
  echo "(a backup is never overwritten)."
  exit 1
fi
tmp=$(mktemp); trap 'rm -f "$tmp"' EXIT
plc_pull "$tmp" || exit 1
now=$(plc_hash "$tmp")
if [ "$now" = "$orig" ]; then
  if [ -f "$MARK" ]; then
    since=$(sed -n 2p "$MARK" | tr -cd '0-9')
    if [ -n "$since" ] && [ -n "${PLC_ST_MTIME:-}" ] && [ "$PLC_ST_MTIME" -ge "$since" ] 2>/dev/null; then   # both from the container's clock
      rm -f "$MARK"
      echo "Stage 2 passed: the PLC runs the original program again (hash $orig), sent in after your change."
      echo "The change check is passed."; exit 0
    fi
    echo "The PLC runs the original program, but its file was not written after stage 1 passed."
    echo "After ./lab reset, the PLC's file keeps the lab image's old date, so a reset alone does not pass: restore your"
    echo "own backup with Update program on the cybics page, press Start PLC after the compile, and run this check again."; exit 1
  fi
  echo "The PLC runs the original program. Make the change first (lines 47 and 49), compile, start, then run this check again."; exit 1
fi
lines() { awk 'END{print NR}' "$1"; }
[ "$(lines "$tmp")" -eq "$(lines "$ORIG")" ] || { echo "The running program has a different number of lines than the original. Change only the numbers in lines 47 and 49; do not add or remove lines."; exit 1; }
bad=$(awk '{sub(/\r$/, "")} NR==FNR{o[FNR]=$0; next} $0 != o[FNR] && FNR != 45 && FNR != 47 && FNR != 49 {print FNR}' "$ORIG" "$tmp" | tr '\n' ' ')
[ -z "$bad" ] || { echo "Lines other than 47 and 49 changed: $bad. Start again from your backup and change only those two lines."; exit 1; }
# line 45 may differ only in its comment: unchanged, blank, or one (* ... *) comment with nothing after it
l45=$(sed -n 45p "$tmp" | tr -d '\r'); o45=$(sed -n 45p "$ORIG" | tr -d '\r')
if [ "$l45" != "$o45" ] && printf '%s\n' "$l45" | grep -qv '^[[:space:]]*$'; then
  inner=$(printf '%s\n' "$l45" | sed -nE 's/^[[:space:]]*\(\*(.*)\*\)[[:space:]]*$/\1/p')
  if ! printf '%s\n' "$l45" | grep -qE '^[[:space:]]*\(\*.*\*\)[[:space:]]*$' || printf '%s' "$inner" | grep -qE '\*\)|\(\*'; then
    echo "Line 45 may only change inside its comment, and it must stay one comment from (* to *) with nothing after it."
    echo "Start again from your backup, and change only the numbers in lines 47 and 49 (and, if you like, the comment)."; exit 1
  fi
fi
norm() { tr -d ' \t\r' | tr 'a-z' 'A-Z'; }
l47=$(sed -n 47p "$tmp" | norm); l49=$(sed -n 49p "$tmp" | norm)
ok=0
[ "$l47" = "IFHPT<65ANDCOMPRESSORSTATE=0ANDGST>50THEN" ] && echo "Line 47 correct: the compressor starts below 65." \
  || { echo "Line 47 not quite: it should start the compressor when hpt is below 65; only the number changes."; ok=1; }
[ "$l49" = "ELSIFHPT<85ANDCOMPRESSORSTATE=1ANDGST>50THEN" ] && echo "Line 49 correct: the compressor stops at 85." \
  || { echo "Line 49 not quite: it should keep the compressor on while hpt is below 85; only the number changes."; ok=1; }
[ "$ok" -eq 0 ] || exit 1
[ -n "${PLC_NOW:-}" ] || { echo "Could not read the PLC container's clock. Run ./lab status, then this check again."; exit 1; }
mkdir -p "$HERE/.run"; printf '%s\n%s\n' "$now" "$PLC_NOW" > "$MARK"
echo "Stage 1 passed: the PLC runs your change (new hash $now)."
echo "Now restore your backup with Update program on the cybics page, press Start PLC after the compile, and run ./lab check M03-E08 $want again."
