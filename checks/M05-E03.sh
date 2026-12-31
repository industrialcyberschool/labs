#!/usr/bin/env bash
# Lab check for M05-E03 (change a factory password): the learner changed the password of OpenPLC's factory account on
# the Users page. ./lab check runs the containment check first. This check then makes, inside the PLC container:
#   1. one sign-in attempt with the factory password (one request to OpenPLC's own /login on 127.0.0.1, never a list):
#      it must be refused (OpenPLC answers "Bad credentials"; a good sign-in redirects to the dashboard);
#   2. one read-only count of the factory account's row in OpenPLC's user table (by the user name only), which must be 1:
#      deleting or renaming the account fails the check, because this lab changes only its password and the CybICS challenges expect it;
#   3. the PLC runtime still runs (plc_lib.sh): changing a password must not stop the plant.
# It never reads, stores, logs or prints the learner's new password, and its output never shows either password or the
# user name. The factory credentials are in this file (they are public: README.md, CybICS documentation); they reach
# the container on standard input, not on a command line.
# ./lab down then ./lab up, or ./lab reset, restore the factory account (the PLC keeps no volume).
set -u
HERE="$(cd "$(dirname "$0")/.." && pwd)"
. "$HERE/checks/plc_lib.sh"
id=$(plc_id)
[ -n "$id" ] || { echo "The PLC container is not running. Run ./lab status, and ./lab reset if needed."; exit 1; }
out=$(docker exec -i "$id" python3 - 2>/dev/null <<'PY'
import http.client, sqlite3, urllib.parse
FACTORY_USER, FACTORY_PASSWORD = "openplc", "openplc"
res = []
try:
    db = sqlite3.connect("file:/CybICS/OpenPLC_v3/webserver/openplc.db?mode=ro", uri=True)
    res.append("COUNT %d" % db.execute("SELECT COUNT(*) FROM Users WHERE username = ?", (FACTORY_USER,)).fetchone()[0])
    db.close()
except Exception:
    res.append("COUNT ERR")
try:
    c = http.client.HTTPConnection("127.0.0.1", 8080, timeout=5)
    body = urllib.parse.urlencode({"username": FACTORY_USER, "password": FACTORY_PASSWORD})
    c.request("POST", "/login", body, {"Content-Type": "application/x-www-form-urlencoded"})
    r = c.getresponse(); page = r.read().decode("utf-8", "replace")
    if r.status in (301, 302, 303) and "dashboard" in (r.getheader("Location") or ""):
        res.append("LOGIN ACCEPTED")
    elif r.status == 200 and "Bad credentials" in page:
        res.append("LOGIN REFUSED")
    else:
        res.append("LOGIN ERR%d" % r.status)
except Exception:
    res.append("LOGIN ERR")
print(" ".join(res))
PY
) || out=""
case "$out" in *"COUNT "*" LOGIN "*) ;; *) echo "The check could not ask the PLC container. Run ./lab status, then this check again."; exit 1 ;; esac
cnt="${out#COUNT }"; cnt="${cnt%% *}"; login="${out##* LOGIN }"
ok=0
case "$cnt" in
  1) echo "The factory account is still there." ;;
  0) echo "The factory account is gone: it was deleted or renamed. This lab changes only its password, and the CybICS challenges expect the account."
     echo "Run ./lab down and then ./lab up, which restore it, and change only its password."; ok=1 ;;
  *) echo "The check could not read the PLC's user table ($cnt). Run ./lab status, then this check again."; exit 1 ;;
esac
case "$login" in
  REFUSED)  echo "The PLC's sign-in refuses the factory password." ;;
  ACCEPTED) echo "The factory password still signs in. On the PLC's Users page, open the factory account, clear the Password field, type your new password, and press Save changes."
            echo "If you did that and your new password does not sign in either, run ./lab down and ./lab up, and repeat the change."; ok=1 ;;
  *)        echo "The PLC's sign-in page did not answer as expected ($login). Run ./lab status, then this check again."; exit 1 ;;
esac
if plc_running; then
  echo "The PLC still runs."
else
  echo "The PLC runtime is stopped. Press Start PLC on the PLC's dashboard page: a password change should never stop the plant."; ok=1
fi
[ "$ok" -eq 0 ] && echo "The factory password check is passed. Your new password lasts until ./lab down or ./lab reset, which restore the factory account."
exit "$ok"
