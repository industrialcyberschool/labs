#!/usr/bin/env bash
# Lab check for M05-E05 (two programs, one CRC): which of tools/m05-approved.st and tools/m05-delivered.st matches the
# SHA-256 in tools/m05-change-record.txt, and the LAST eight hex digits of the other file's hash (the video shows only
# the first 16 digits of each hash, so the answer is not readable in the footage: M05 G3 r2). The learner works in
# the attacker terminal (/course/tools is this labs folder's tools/, read only); this check reads the same files here.
# ./lab check runs the containment check first (the episode's lab runs in the attacker terminal).
# The reference is computed live from the files, never from constants, so a checkout with other line ends cannot pass
# with stale values: if no file (or both) matches the note, the files were changed, and the check says so.
# It asks which file matches first, and asks for the eight digits only after that answer is right, so a guess cannot pass.
set -u
HERE="$(cd "$(dirname "$0")/.." && pwd)"
. "$HERE/checks/plc_lib.sh"   # plc_hash
T="$HERE/tools"
for f in m05-approved.st m05-delivered.st m05-change-record.txt; do
  [ -f "$T/$f" ] || { echo "tools/$f is missing. Run git restore tools/ in the labs folder."; exit 1; }
done
ref=$(grep -oE '[0-9a-fA-F]{64}' "$T/m05-change-record.txt" | head -n1 | tr 'A-F' 'a-f')
ha=$(plc_hash "$T/m05-approved.st"); hd=$(plc_hash "$T/m05-delivered.st")
if [ -n "$ref" ] && [ "$ha" = "$ref" ] && [ "$hd" != "$ref" ]; then
  match=approved; other="$hd"
elif [ -n "$ref" ] && [ "$hd" = "$ref" ] && [ "$ha" != "$ref" ]; then
  match=delivered; other="$ha"
else
  echo "The lab files in tools/ have been changed, so neither program matches the change note as the course wrote them."
  echo "Run git restore tools/ in the labs folder (on Windows, inside your WSL home folder), then this check again."; exit 1
fi
echo
echo "In the attacker terminal you ran crc32.py and sha256sum on both programs, and cat on the change note."
printf 'Question 1: which file matches the change note? Type approved or delivered: '
read -r a1 || a1=""
a1=$(printf '%s' "$a1" | tr -d ' ' | tr 'A-Z' 'a-z' | sed -e 's/^m05-//' -e 's/\.st$//')
case "$a1" in approved|delivered) ;; *) echo "Type approved or delivered, the part of the file name after m05-. Run ./lab check M05-E05 again."; exit 1 ;; esac
if [ "$a1" != "$match" ]; then
  echo "Not quite: compare all 64 digits of each sha256sum line with the hash in the change note, not the CRC and not the names."
  echo "Run ./lab check M05-E05 again when you have found the match."; exit 1
fi
echo "Correct: m05-$match.st has the hash in the change note."
printf 'Question 2: what are the LAST eight hex digits of the OTHER file'"'"'s SHA-256 hash? '
read -r a2 || a2=""
a2=$(printf '%s' "$a2" | tr -d ' :' | tr 'A-F' 'a-f')
if [ "$a2" = "${other: -8}" ]; then
  echo "Correct: the other program has the same CRC, but a completely different hash."
  echo "The integrity check is passed."; exit 0
fi
# the CRC is also eight hex digits; if this computer has Python, recognise it (the same CRC as tools/crc32.py)
crc=$(python3 -c 'import sys, zlib; print("%08x" % (zlib.crc32(open(sys.argv[1], "rb").read()) & 0xFFFFFFFF))' "$T/m05-approved.st" 2>/dev/null || true)
case "$a2" in
  "${crc:-no crc}") echo "Not quite: that is the CRC, which both files share. Type the last eight digits of the other file's SHA-256 hash." ;;
  "${ref: -8}") echo "Not quite: those are the digits of the matching file. Type the last eight digits of the other file's hash." ;;
  "${other:0:8}") echo "Not quite: those are the first eight digits. Type the last eight, at the right end of the hash, just before the file name." ;;
  *[!0-9a-f]*|"") echo "Not quite: a SHA-256 hash has only the digits 0-9 and the letters a-f. Type the last eight of the other file's hash." ;;
  *) echo "Not quite: type the last eight digits of the other file's hash, the eight just before the file name." ;;
esac
exit 1
