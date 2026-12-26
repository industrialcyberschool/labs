# Industrial Cyber School: the course lab

This is the lab for the free OT security course of Industrial Cyber School. The plant is
[CybICS](https://github.com/CybICS-lab/CybICS), an open-source training plant (MIT licence): a gas storage tank, a
compressor, a high-pressure tank, a PLC and an HMI. It runs in Docker on your own computer.

## What you need

- A computer with **16 GB of RAM** (the base lab itself uses well under 1 GB, but your browser and Docker need room).
- **Docker 28 or newer**: Docker Desktop on Windows (with WSL 2) or macOS, or Docker Engine with the Compose plugin on
  Linux. Older engines also expose ports on 127.0.0.1 to the local network, so `./lab up` refuses them.
- **Disk space:** about 4.5 GB for the base lab, and about 14 GB more if you also start the Kali desktop and the
  engineering workstation (`./lab up full`).
- A terminal with `bash`: on Windows, use the WSL 2 terminal (for example Ubuntu).

## Start, check, stop

```
./lab up                 # start the plant; the first start downloads the images (about 4 GB on disk)
./lab check              # is the lab healthy and contained?
./lab check M01-E05      # the lab check of an episode; it prints the flag when you got it right
./lab status             # containers, memory and the web addresses
./lab plc-backup plc-original.st   # copy the program the course PLC runs into a file, and print its SHA-256
./lab reset              # back to the start state (deletes what the lab saved)
./lab down               # stop the lab
./lab up full            # also start the Kali desktop and the engineering workstation (about 14 GB more)
```

When the lab is up, `./lab up` prints the addresses. The HMI is at `http://127.0.0.1:1881`: type it into your
browser, because the lab refuses links that you click on other websites (also on this page).

### Signing in to the course PLC

The OpenPLC page (`http://127.0.0.1:8080`) asks you to sign in. The lab keeps OpenPLC v3's factory account, as the
CybICS documentation lists it ([CybICS v1.2.8 documentation](https://github.com/CybICS-lab/CybICS/blob/v1.2.8/doc/README.md)):
user name `openplc`, password `openplc`. It works only inside this lab, from this computer. A real controller should never
keep a factory or documented password: changing it is the first step of hardening any PLC. The videos never show
or speak it; they point here.

This account can stop the PLC and change its program. Use it only as an episode asks, and if the plant no longer
behaves as expected, run `./lab reset` to go back to the start state.

## How the lab is contained

The lab is built so that nothing in it can reach your network, your computer or the internet, and only your own
computer can open its pages:

- The plant's containers sit on an internal Docker network. It has no route out, and your computer has no address
  on it, so the PLC, the HMI and the attacker machine cannot reach the internet, your router or your computer's
  services.
- The web pages are published on **127.0.0.1 only**. One small proxy container forwards each page to a fixed
  address in the lab. Nothing in the lab can reach the proxy, and the proxy has no NAT and makes no name lookups.
- The proxy only answers pages that your browser opened as `127.0.0.1` or `localhost`, and it refuses requests that
  another website sends: posts and WebSocket connections from another origin, and links or redirects that the browser
  marks as cross-site. So a website you visit cannot drive the lab's attacker terminal, or send you to an OpenPLC
  action such as stopping the PLC, through your browser. Type the lab's addresses yourself, or use bookmarks. This needs
  a current browser (Chrome or Edge 76+, Firefox 90+, Safari 16.4+), and pages on other ports of this computer count
  as the same site, so don't serve untrusted web pages locally while the lab runs.
- No container uses the host network, mounts the Docker socket or runs privileged.

The attacker terminal gives a shell inside the lab without a password, as in CybICS itself.
127.0.0.1 means every user and every program on this computer: anyone who can log in to your computer can open the
lab's pages, so don't run the lab on a computer that you share with people
you don't trust. The landing page's own web shell is switched off; use the attacker terminal instead.

The lab's containers restart with Docker, so after a reboot the lab is back until you run `./lab down`. Run
`./lab check` after a restart, and `./lab down` when you are done.

`./lab check` tests all of this every time it runs, and it also checks that the plant works. If the check ever
fails, run `./lab down` and do not use the lab until it passes again.

**Only attack systems that you own or are allowed to test.** Everything in this course runs against this lab.

## When something goes wrong

| Problem | What to do |
|---|---|
| "Docker is not running" | Start Docker Desktop, or the Docker service on Linux, and wait until it is ready |
| Linux: "permission denied" and `docker.sock` | Your account is not in the `docker` group yet. Run `sudo usermod -aG docker $USER`, then log out and in again. Do not run `sudo ./lab`. The group grants root-level rights, so add only accounts that you trust ([Docker: Linux post-installation steps](https://docs.docker.com/engine/install/linux-postinstall/)) |
| "another network already uses the lab addresses" | You run CybICS on its own as well. Stop it with `./cybics.sh stop` in its folder |
| A port is already in use | Move that page to another port, for example `LAB_PORT_HMI=11881 ./lab up` (the names are in `compose.yml`) |
| The plant is "still starting" | The high-pressure tank fills up during the first one to two minutes. Wait, then run the check again |
| Anything else | `./lab reset`, and if that does not help, report it with the form in the errata repository |
| Windows: "bad interpreter", "Permission denied" or a slow lab | Clone the repository inside your WSL home folder (for example `~/labs`), not under `/mnt/c` |
| Windows: "Docker is not installed" in WSL | In Docker Desktop, turn on WSL integration for your distribution (Settings → Resources → WSL integration) |
| "403 Forbidden" or "Refused: links from other websites" | You clicked a link to the lab on another website. Type the address into your browser yourself, or open it from the terminal where `./lab up` printed it. A bare "403 Forbidden" can also mean another hostname than `127.0.0.1` or `localhost` |

## Tested on

| System | Status |
|---|---|
| Linux, Docker Engine 28 | Tested (2026-12-25) |
| Windows, Docker Desktop with WSL 2 | **Not tested yet.** In Docker Desktop, turn on WSL integration for your distribution (Settings → Resources → WSL integration), and clone the repository inside your WSL home folder |
| macOS (Intel and Apple Silicon), Docker Desktop | **Not tested yet** |

Docker Desktop shows its own version number (4.x). The launcher checks the Docker Engine version: run
`docker version` and look at the Server's version, which must be 28 or newer.

## Versions

The plant is CybICS v1.2.8, and every image is pinned by its digest, so the lab you run is the lab the episodes were
recorded with. The tag of this repository is the lab tag that every video description names.

To run exactly the lab of an episode, check out the tag that its description names, for example:

```
git fetch --tags
git checkout <lab tag>   # the tag from the video description; Git then says "detached HEAD", which is expected
./lab down; ./lab up
```
