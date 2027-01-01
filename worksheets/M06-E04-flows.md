# Worksheet M06-E04: the plant's flow list

Industrial Cyber School · Module M06, episode "Data flows: what must talk to what" · CC BY-SA 4.0

Fill one line for each flow. The recorded lines come from `captures/plant-normal.pcap` (Wireshark: Statistics →
Conversations, TCP tab). The drawn lines are not in the recording. Then run `./lab check M06-E04`.

## Recorded lines (from the file)

| Source | Destination | Port | Who starts it | How often | Level pair | Keep or fix |
|---|---|---|---|---|---|---|
| | PLC 172.18.0.3 | 502 | | | | |
| | PLC 172.18.0.3 | 502 | | | | |

## Drawn lines (not in the recording)

| Source | Destination | Port | Who starts it | How often | Level pair | Keep or fix |
|---|---|---|---|---|---|---|
| hwio 172.18.0.2 | PLC 172.18.0.3 | 502 | the simulator (in a real plant, the PLC polls its I/O) | dozens of times a second | 0 and 1 | |
| landing page 172.18.0.20 | PLC 172.18.0.3 | 502 | the landing page, while a lesson page with live values is open | on demand | lab tool, no level | |
| attacker terminal 172.18.0.100 | PLC 172.18.0.3 | 502 | the terminal, playing an office PC | once | 4 → 1 | |

"Keep or fix": keep a flow that the architecture needs; fix one that crosses levels it should not, and write how.
