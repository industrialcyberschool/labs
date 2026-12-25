#!/usr/bin/env bash
# Lab check for M00-E02 (permissions): practice/hello.sh ships without execute permission, on purpose.
# The check passes when the learner has made it executable. A self-check: it changes nothing.
set -u
HERE="$(cd "$(dirname "$0")/.." && pwd)"
f="$HERE/practice/hello.sh"
[ -f "$f" ] || { echo "practice/hello.sh is missing. Run git restore practice/hello.sh in the labs folder."; exit 1; }
if [ ! -x "$f" ]; then
  echo "practice/hello.sh has no execute permission yet: ls -l practice/hello.sh shows no x."
  echo "Fix it with chmod +x practice/hello.sh, and run this check again."
  exit 1
fi
out=$("$f" 2>&1) || { echo "practice/hello.sh did not run: $out"; exit 1; }
echo "$out"
echo "practice/hello.sh is executable and ran. The permissions check is passed."
echo "git status now shows a mode change on that file. That is expected, and git restore practice/hello.sh undoes it."
exit 0
