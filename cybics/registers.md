# Plant register map (lab profile "cybics", CybICS v1.2.8)

The register map of the course lab. Extracted from the pinned upstream release
(CybICS v1.2.8, commit `b29e74b`):

- PLC program: `software/OpenPLC/cybICS.st` (Structured Text, `TaskMain` every 50 ms), located variables `AT %…`
- Process simulation: `software/hwio-virtual/hardwareAbstraction.py` (`physical_process_thread`), a Modbus/TCP **client**
  of the PLC: every ≈ 20 ms it reads coils 0–3 and writes the process values below; one physics tick ≈ 1 s
- OpenPLC v3 Modbus server mapping: `%QX0.n` → coil n, `%MW n` → HR 1024 + n (FUXA shows HR + 1)

**Verified live** on 2026-12-22 with FC 01/03 reads from the attacker container inside the contained lab
(thresholds below observed).

## The process

Gas pressure control. A supply refills the **gas storage tank (GST)**; a **compressor** moves gas into the
**high-pressure tank (HPT)**; a **system valve** feeds the consumer. Pressures are integers 0–255, unit "bar" in CybICS.

| Rule (auto mode) | Where | Live 2026-12-22 |
|---|---|---|
| Refill on when GST < 60, off at GST ≥ 240 | `cybICS.st` (gst latch) | refill on below 60 |
| Compressor on when HPT < 60 and GST > 50; off at HPT ≥ 90 or GST ≤ 50 (interlock) | `cybICS.st` (compressor latch) | off at HPT 90; chatters at GST ≈ 50 |
| System valve open while 50 < HPT < 100 | `cybICS.st` | opened at HPT 51 |
| System operational (`sysSen`) while 50 < HPT < 100 and valve open | `hardwareAbstraction.py` | 1 in 60–90 |
| **Blowout valve** (mechanical, not PLC-controlled): opens above 220, closes below 201, vents slower than the compressor fills | `hardwareAbstraction.py` | opened at 220; HPT still rose to 225 |

The plant has **no safety instrumented system (SIS)**: the blowout valve is a mechanical relief in the simulation, and
`stop` is a PLC function. There is **no pump** (the compressor is drawn with the pump symbol in E01).

## Network (contained profile; same addresses as upstream)

| Host | IP | Role |
|---|---|---|
| hwio | 172.18.0.2 | Process simulation; plant view (classic / 3-D) on 8090, `/api/state` |
| openplc | 172.18.0.3 | OpenPLC v3: Modbus/TCP 502, S7 102, DNP3 20000, EtherNet/IP 44818, web UI 8080 |
| fuxa | 172.18.0.4 | HMI (FUXA) on 1881, polls the PLC every 1 s |
| opcua | 172.18.0.5 | OPC UA server 4840 (mirrors the process values every 2 s) |
| s7com | 172.18.0.6 | S7comm endpoint 1102 |
| engineeringws | 172.18.0.10 | Engineering workstation (noVNC 6080) |
| landing | 172.18.0.20 | Landing page, Theory Path, CTF (upstream: host network) |
| ids | 172.18.0.21 | IDS web UI 8443 (upstream: host network; sees only its own traffic when contained) |
| attack-shell / attack-machine | 172.18.0.100 | Attacker terminal 7681, Kali desktop 6081 |

## PLC (172.18.0.3, unit 1): coils

| Coil | Variable | Meaning | Written by |
|---|---|---|---|
| 0 | `heartbeat` (%QX0.0) | Blinks, 20 scans off / 20 on | PLC every scan. **Forced every scan: writes do not persist** |
| 1 | `compressor` (%QX0.1) | Compressor on | PLC in auto or stop: **Forced every scan** then; holds its last value in manual mode, so writable only in manual |
| 2 | `systemValve` (%QX0.2) | System valve open | as coil 1 |
| 3 | `gstSig` (%QX0.3) | Refill of the GST from the supply | as coil 1 |

## PLC (172.18.0.3, unit 1): holding registers

| HR address | Modicon | Variable | Type | Meaning | Written by |
|---|---|---|---|---|---|
| 1124 | 41125 | `gst` (%MW100) | UINT | GST pressure, 0–255 | hwio every ≈ 20 ms. **Forced by the simulation: writes do not persist** (they only fool the PLC until the next update) |
| 1126 | 41127 | `hpt` (%MW102) | UINT | HPT pressure, 0–255 | hwio. **Forced by the simulation: writes do not persist** (the real tank keeps its own value) |
| 1128 | 41129 | `stop` (%MW104) | UINT | 0 = run, ≠ 0 = stop (outputs off) | setpoint: HMI STOP button; persists |
| 1130 | 41131 | `manual` (%MW106) | UINT | 0 = automatic, ≠ 0 = manual (the PLC stops assigning outputs) | setpoint: HMI switch; persists |
| 1132 | 41133 | `systemSen` (%MW108) | UINT | System operational 0/1 | hwio. **Forced by the simulation: writes do not persist** |
| 1134 | 41135 | `boSen` (%MW110) | UINT | Blowout valve open 0/1 | hwio. **Forced by the simulation: writes do not persist** |
| 1200–1206 | 41201–41207 | (%MW176–182) | UINT | ASCII words of a CTF flag (`wireshark_capture`) | hwio. **Forced by the simulation** |
| 1224 | 41225 | `compressorState` (%MW200) | UINT | Compressor latch | PLC in auto, re-evaluated every scan |
| 1226 | 41227 | `gstState` (%MW202) | UINT | Refill latch | PLC in auto, re-evaluated every scan |

No discrete inputs or input registers are used; HR 0–1023 (%QW) are all 0. S7 (Snap7, port 102) exposes %MW n as
DB1002 byte offset 2n (e.g. `stop` = DB1002.DBW208); DNP3 exposes %MW n as analog output 1024 + n.

## Known simulator limit: the process pauses without the PLC

Measured 2026-12-22: when the PLC is unreachable, `hwio`
stays in its reconnect loop and the physics does not step (HPT 71 → 73 bar in 30 s with the compressor coil on). So the lab
cannot show a process running on without its controller. Also: `docker restart` of `openplc` keeps the PLC running for the
10 s grace period (PID 1 is a shell script and ignores SIGTERM); the real outage is the ≈ 2.5–3.5 s after SIGKILL.
