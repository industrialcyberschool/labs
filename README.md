<div align="center">

# Industrial Cyber School: the course lab

**Hands-on OT security, from PLC to policy.** A contained training plant on your own computer, for the free video course.

[![Code: MIT](https://img.shields.io/badge/code-MIT-5A6672.svg)](LICENSE)
[![Website](https://img.shields.io/badge/web-industrialcyberschool.com-15191E.svg)](https://industrialcyberschool.com)
[![YouTube: launching soon](https://img.shields.io/badge/YouTube-launching%20soon-FF0000?logo=youtube&logoColor=white)](https://www.youtube.com/@industrialcyberschool)

</div>

This is the lab for the free OT security course of [Industrial Cyber School](https://industrialcyberschool.com). The
plant is [CybICS](https://github.com/CybICS-lab/CybICS), an open-source training plant (MIT licence): a gas storage
tank, a compressor, a high-pressure tank, a PLC and an HMI. It runs in Docker on your own computer, on an internal
network with no route out, and its pages open on `127.0.0.1` only.

**Contents:** [What you need](#what-you-need) · [Quick start](#quick-start) · [Commands](#commands) ·
[What runs in the lab](#what-runs-in-the-lab) · [Signing in](#signing-in-to-the-course-plc) ·
[Capturing](#capturing-in-the-lab-networking-module) · [How the lab is contained](#how-the-lab-is-contained) ·
[Troubleshooting](#when-something-goes-wrong) · [Versions](#versions) · [Licence](#licence-and-credits)

## What you need

| | |
|---|---|
| **Memory** | A computer with **16 GB of RAM** (the base lab itself uses well under 1 GB, but your browser and Docker need room) |
| **Docker** | **Docker 28 or newer**: Docker Desktop on Windows (with WSL 2) or macOS, or Docker Engine with the Compose plugin on Linux. Older engines also expose ports on 127.0.0.1 to the local network, so `./lab up` refuses them |
| **Disk space** | About 4.5 GB for the base lab, and about 14 GB more if you also start the Kali desktop and the engineering workstation (`./lab up full`) |
| **Terminal** | A terminal with `bash`: on Windows, use the WSL 2 terminal (for example Ubuntu) |

## Quick start

```
git clone https://github.com/industrialcyberschool/labs.git
cd labs
./lab up                 # start the plant; the first start downloads the images (about 4 GB on disk)
./lab check              # is the lab healthy and contained?
```

When the lab is up, `./lab up` prints the addresses. The HMI is at `http://127.0.0.1:1881`: type it into your
browser, because the lab refuses links that you click on other websites (also on this page).

On Windows, clone the repository inside your WSL home folder (for example `~/labs`), not under `/mnt/c`.

## Commands

```
./lab up                 # start the plant; the first start downloads the images (about 4 GB on disk)
./lab check              # is the lab healthy and contained?
./lab check M01-E05      # the lab check of an episode; it prints the flag when you got it right
./lab status             # containers, memory and the web addresses
./lab plc-backup plc-original.st   # copy the program the course PLC runs into a file, and print its SHA-256
./lab capture mine.pcap 30         # record for 30 s what the attacker terminal sees, into a file (networking module)
./lab reset              # back to the start state (deletes what the lab saved)
./lab down               # stop the lab
./lab up full            # also start the Kali desktop and the engineering workstation (about 14 GB more)
```

### The episode checks

An episode with a lab task names its check, for example `./lab check M01-E05`. The checks are the files in
[`checks/`](checks/), one per episode ID. Every check first runs the containment check, so the lab must be running;
a few checks only read files in your labs folder, and those also run with the lab stopped. The flag a check prints
is a self-check, not a secret.

## What runs in the lab

The web pages, as `./lab up` and `./lab status` print them (the port names for `LAB_PORT_…` are in
[`compose.yml`](compose.yml)):

| Page | Address |
|---|---|
| HMI (FUXA) | `http://127.0.0.1:1881` |
| Plant view | `http://127.0.0.1:8090` |
| OpenPLC | `http://127.0.0.1:8080` |
| Landing page, Theory Path, CTF | `http://127.0.0.1:8082` |
| Attacker terminal | `http://127.0.0.1:7681` |
| IDS | `http://127.0.0.1:8443` |
| Kali desktop (`./lab up full` only) | `http://127.0.0.1:6081/vnc.html` |
| Engineering workstation (`./lab up full` only) | `http://127.0.0.1:6080/vnc.html` |

Inside the lab, on the network 172.18.0.0/24, as the attacker terminal's welcome banner lists them:

| Machine | Address | Service |
|---|---|---|
| hwio (plant simulator) | 172.18.0.2 | |
| OpenPLC (the PLC) | 172.18.0.3 | Modbus 502 |
| FUXA (the HMI) | 172.18.0.4 | web 1881 |
| OPC UA gateway | 172.18.0.5 | 4840 |
| S7 gateway | 172.18.0.6 | 1102 |
| Engineering workstation (engineering and full profiles) | 172.18.0.10 | |
| Landing page | 172.18.0.20 | |
| IDS | 172.18.0.21 | |
| Attacker terminal | 172.18.0.100 | |
| Web proxy | 172.18.0.250 | your browser's way in |

## Signing in to the course PLC

The OpenPLC page (`http://127.0.0.1:8080`) asks you to sign in. The lab keeps OpenPLC v3's factory account, as the
CybICS documentation lists it ([CybICS v1.2.8 documentation](https://github.com/CybICS-lab/CybICS/blob/v1.2.8/doc/README.md)):
user name `openplc`, password `openplc`. It works only inside this lab, from this computer. A real controller should never
keep a factory or documented password: changing it is the first step of hardening any PLC. The videos never show
or speak it; they point here.

This account can stop the PLC and change its program. Use it only as an episode asks, and if the plant no longer
behaves as expected, run `./lab reset` to go back to the start state.

In the security fundamentals module you change this account's password. Your new password lasts until `./lab down`
(then `./lab up`) or `./lab reset`, which restore the factory account, because later episodes and the CybICS
challenges expect it. A restart of Docker or of your computer keeps it.

### Signing in to the HMI

The HMI (`http://127.0.0.1:1881`) has accounts with different roles. These are CybICS's lab accounts, from the
[CybICS FUXA README](https://github.com/CybICS-lab/CybICS/blob/v1.2.8/software/FUXA/README.md) (MIT licence). They are
lab-only, like every password on this page:

| User name | Password | Role |
|---|---|---|
| `viewer` | `viewer` | can only view the plant |
| `operator` | `operator` | can operate the plant |

The episodes use only these two roles. A real HMI never keeps documented passwords like these.

## Capturing in the lab (networking module)

```
./lab capture mine.pcap 30                    # 30 s (the default); at most 120 s
./lab capture mine-502.pcap 30 "tcp port 502" # with a capture filter of your own, on top of the default
./lab capture all.pcap 30 --all               # no default filter (see below)
```

`./lab capture` first runs the containment check. Then it runs `tcpdump` in the attacker terminal, so the file holds
only what that terminal can see, and it copies the file into your labs folder (a copy stays in the terminal under
`/root/captures/`). It prints the number of frames. It never overwrites a file: choose a new name for every capture.
While it runs, make your own traffic in the attacker terminal, for example `ping -c 3 172.18.0.3`.

The default capture filter is `not host 172.18.0.250`: it leaves out the web proxy, so your own browser session
(every key you press in the terminal, and everything it shows) stays out of the file. **With `--all`, the file holds
your own browser session.** Keep such a file to yourself, and delete it when you are done, together with its copy in
the attacker terminal (`rm /root/captures/<name>` there).

Captures stay on your computer. Open them in Wireshark; Wireshark does not need its capture driver for that.

### The course capture files (`captures/`)

| File | What it holds |
|---|---|
| [`plant-normal.pcap`](captures/plant-normal.pcap) | Two minutes of the course plant in normal operation, recorded on 2026-12-28 with CybICS v1.2.8. The recording starts as the HMI (172.18.0.4) and the OPC UA gateway (172.18.0.5) connect to the PLC (172.18.0.3), so it begins with their ARP frames; after that, each keeps one connection open. |
| [`plant-challenge.pcap`](captures/plant-challenge.pcap) | Two more minutes of the same plant, recorded the same day, with one extra client in it. It belongs to the networking module's challenge, so it is not described here. |
| [`l2-examples.pcap`](captures/l2-examples.pcap) | Constructed frames, not a recording: the examples of the Ethernet episodes, with documentation addresses. |

How the two recordings were made: on the lab's network bridge, from the host side, with `tcpdump` in promiscuous mode
and the capture filter `(ip or arp) and not host 172.18.0.250 and not host 172.18.0.2`. That leaves out the web proxy
(and with it every browser session), the plant simulator hwio, and the host's own IPv6 traffic. The plant ran in a
studio copy of this lab on other addresses; the files were then mapped to the lab's own addresses (172.18.0.x) in the
IP and ARP headers, with the checksums recomputed, and checked for anything other than ARP and Modbus/TCP. Both files
are under CC BY-SA 4.0.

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
| The OpenPLC password field does not take your new password, or your new password does not sign in | The Password field on the user page starts pre-filled; clear it before you type. OpenPLC also signs you out after five idle minutes, and a Save changes after that does not save, so sign in again and repeat the change. If your new password still does not sign in, run `./lab down` and `./lab up` (which restore the factory account) and repeat the change, clearing the Password field first |
| A port is already in use | Move that page to another port, for example `LAB_PORT_HMI=11881 ./lab up` (the names are in [`compose.yml`](compose.yml)) |
| The plant is "still starting" | The high-pressure tank fills up during the first one to two minutes. Wait, then run the check again |
| "403 Forbidden" or "Refused: links from other websites" | You clicked a link to the lab on another website. Type the address into your browser yourself, or open it from the terminal where `./lab up` printed it. A bare "403 Forbidden" can also mean another hostname than `127.0.0.1` or `localhost` |
| Windows: "bad interpreter", "Permission denied" or a slow lab | Clone the repository inside your WSL home folder (for example `~/labs`), not under `/mnt/c` |
| Windows: "Docker is not installed" in WSL | In Docker Desktop, turn on WSL integration for your distribution (Settings → Resources → WSL integration) |
| Anything else | `./lab reset`, and if that does not help, report it with the form in the [errata repository](https://github.com/industrialcyberschool/errata) |

### Tested on

| System | Status |
|---|---|
| Linux, Docker Engine 28 | Tested (2026-12-25) |
| Windows, Docker Desktop with WSL 2 | **Not tested yet.** In Docker Desktop, turn on WSL integration for your distribution (Settings → Resources → WSL integration), and clone the repository inside your WSL home folder |
| macOS (Intel and Apple Silicon), Docker Desktop | **Not tested yet** |

Docker Desktop shows its own version number (4.x). The launcher checks the Docker Engine version: run
`docker version` and look at the Server's version, which must be 28 or newer.

## Updating the labs folder

New episodes add files to this folder (for example capture files and lab checks). If a file that an episode names is
missing, update your copy in the labs folder:

```
./lab down
git pull
./lab up
```

If you downloaded a ZIP instead of cloning, download it again. To stay on the lab of one episode, see Versions below.

## Versions

The plant is CybICS v1.2.8, and every image is pinned by its digest, so the lab you run is the lab the episodes were
recorded with. The tag of this repository is the lab tag that every video description names.

To run exactly the lab of an episode, check out the tag that its description names, for example:

```
git fetch --tags
git checkout <lab tag>   # the tag from the video description; Git then says "detached HEAD", which is expected
./lab down; ./lab up
```

## Licence and credits

- The lab's own code (the `lab` launcher, the checks and tools) is under the MIT License ([LICENSE](LICENSE)).
- The course capture files in `captures/` are under CC BY-SA 4.0.
- The worksheets in `worksheets/` (Markdown and PDF, for printing) are under CC BY-SA 4.0.
- The plant is [CybICS](https://github.com/CybICS-lab/CybICS) (MIT licence), pinned at v1.2.8 by image digest.
  `compose.yml` is generated from CybICS's own compose file; its licence is in [NOTICE](NOTICE). The course PLC program
  `practice/cybICS.st` is copied unchanged from CybICS, with its licence in
  [`practice/cybICS.LICENSE`](practice/cybICS.LICENSE). Thanks to the CybICS project for an open training plant.

## Support the course

The course is free. If it helps you, you can buy the author a coffee.

[![Buy me a coffee](https://img.shields.io/badge/Buy%20me%20a%20coffee-support-FFDD00?logo=buymeacoffee&logoColor=black)](https://buymeacoffee.com/mniedermaier)

---

<div align="center">

**Part of [Industrial Cyber School](https://industrialcyberschool.com)** · made with AI, reviewed by a human OT security expert

[Lab](https://github.com/industrialcyberschool/labs) · [Portfolio template](https://github.com/industrialcyberschool/portfolio-template) · [OT Security Notes](https://github.com/industrialcyberschool/notes) · [Errata](https://github.com/industrialcyberschool/errata) · [Website](https://industrialcyberschool.com) · [YouTube (launching soon)](https://www.youtube.com/@industrialcyberschool)

</div>
