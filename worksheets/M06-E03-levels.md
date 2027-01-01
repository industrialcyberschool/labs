# Worksheet M06-E03: the course plant on the Purdue levels

Industrial Cyber School · Module M06, episode "Mapping the course plant onto the Purdue levels" · CC BY-SA 4.0

Place each card on the floor that matches **what the system does**, not where it sits on the network.
Write the card's name on the floor, with one reason. Then compare with the episode, and run `./lab check M06-E03`.

## The cards

| Card | Address | What it is in the lab |
|---|---|---|
| hwio | 172.18.0.2 | the plant simulator: tanks, valves, sensors and the compressor |
| OpenPLC | 172.18.0.3 | the PLC, Modbus TCP on port 502 |
| FUXA | 172.18.0.4 | the HMI, in your browser |
| OPC UA gateway | 172.18.0.5 | reads the PLC and offers its values on OPC UA, port 4840 |
| S7 gateway | 172.18.0.6 | answers S7 requests on port 1102 |
| Engineering workstation | 172.18.0.10 | programs the PLC (engineering and full profiles only) |
| Attacker terminal | 172.18.0.100 | your terminal in the lab |

The addresses are the ones in the attacker terminal's welcome text and in `compose.yml`.

## The tower

| Level | What belongs here | Your cards, and one reason each |
|---|---|---|
| 5 | enterprise network, internet-facing services | |
| 4 | business systems: office PCs, e-mail, ERP | |
| 3.5 | *the small network where the office and the plant meet (a DMZ in a real plant)* | |
| 3 | site operations: historian, site servers, engineering | |
| 2 | supervisory control: HMI, operator screens | |
| 1 | basic control: PLCs and controllers | |
| 0 | the physical process: sensors, actuators, the plant | |

Keep this page: your plant security file page "Our plant's architecture" builds on it.
