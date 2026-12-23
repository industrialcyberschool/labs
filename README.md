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
./lab reset              # back to the start state
./lab down               # stop the lab
./lab up full            # also start the Kali desktop and the engineering workstation (about 14 GB more)
```

When the lab is up, `./lab up` prints the addresses. The HMI is at http://127.0.0.1:1881.

## How the lab is contained

The lab is built so that nothing in it can reach your network, your computer or the internet, and only your own
computer can open its pages:

- The plant's containers sit on an internal Docker network. It has no route out, and your computer has no address
  on it, so the PLC, the HMI and the attacker machine cannot reach the internet, your router or your computer's
  services.
- The web pages are published on **127.0.0.1 only**. One small proxy container forwards each page to a fixed
  address in the lab. Nothing in the lab can reach the proxy, and the proxy has no NAT and makes no name lookups.
- The proxy only answers pages that your browser opened as `127.0.0.1` or `localhost`, and it refuses requests that
  another website sends. So a website you visit cannot drive the lab's attacker terminal through your browser.
- No container uses the host network, mounts the Docker socket or runs privileged.

The attacker terminal gives a shell inside the lab without a password, as in CybICS itself.
Anyone who can log in to your computer can open them, so don't run the lab on a computer that you share with people
you don't trust. The landing page's own web shell is switched off; use the attacker terminal instead.

`./lab check` tests all of this every time it runs, and it also checks that the plant works. If the check ever
fails, run `./lab down` and do not use the lab until it passes again.

**Only attack systems that you own or are allowed to test.** Everything in this course runs against this lab.

## When something goes wrong

| Problem | What to do |
|---|---|
| "Docker is not running" | Start Docker Desktop, or the Docker service on Linux, and wait until it is ready |
| "another network already uses the lab addresses" | You run CybICS on its own as well. Stop it with `./cybics.sh stop` in its folder |
| A port is already in use | Move that page to another port, for example `LAB_PORT_HMI=11881 ./lab up` (the names are in `compose.yml`) |
| The plant is "still starting" | The high-pressure tank fills up during the first one to two minutes. Wait, then run the check again |
| Anything else | `./lab reset`, and if that does not help, report it with the form in the errata repository |
| Windows: "bad interpreter" or `\r` errors | The files got Windows line endings. Clone the repository inside WSL, not in Windows |

## Versions

The plant is CybICS v1.2.8, and every image is pinned by its digest, so the lab you run is the lab the episodes were
recorded with. The tag of this repository is the lab tag that every video description names.
