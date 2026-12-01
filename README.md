# NetSec Lab-as-Code: Multi-Zone Purple Team Simulation

A reproducible, Git-versioned network security lab built with **Containerlab**, **FRRouting (FRR)**, **Suricata / tcpdump**, and **Bash automation**. This project models a segmented enterprise network to simulate a multi-stage intrusion chain (**DMZ-to-Internal Lateral Pivot & Outbound C2**), capture mirrored network telemetry, and validate inter-zone containment policies.

---

## Architecture Overview

The topology defines five containerized nodes wired via isolated point-to-point `veth` pairs inside dedicated Linux network namespaces:

```text
                       [ net-sensor ] (Passive Sensor / SPAN)
                              ▲
                              │ eth1 (tc mirred egress mirror)
                              │ eth4
[ ext-c2 ] ───eth1────eth1─── [ edge-router (FRR) ] ───eth2────eth1─── [ dmz-app ]
(10.20.1.10)                  (10.20.1.1 / .2.1 / .3.1)                 (10.20.2.10:8080)
                                      │
                                     eth3
                                      │
                                     eth1
                              [ corp-internal ]
                              (10.20.3.10:9000)
```

### Network Zones & Nodes

| Node | Role | Subnet / IP | Key Services & Tools |
| :--- | :--- | :--- | :--- |
| **`ext-c2`** | External Attacker & C2 Listener | `10.20.1.10/24` | `nmap`, `curl`, `netcat` listener (`TCP/4444`) |
| **`edge-router`** | Perimeter & Inter-Zone Gateway | `10.20.1.1`, `10.20.2.1`, `10.20.3.1` | FRRouting (`frr:10.0.1`), `iptables` / blackhole routing, `tc` port mirroring |
| **`dmz-app`** | Exposed DMZ Application / Pivot Host | `10.20.2.10/24` | Python HTTP service (`TCP/8080`), C2 beacon client |
| **`corp-internal`** | Restricted Internal LAN Target | `10.20.3.10/24` | Internal Python service (`TCP/9000`) |
| **`net-sensor`** | Passive Network Security Monitor | Mirrored via `eth1` | `tcpdump`, **Suricata** IDS with custom MITRE ATT&CK rules |

---

## Repository Structure

```text
netsec-lab/
├── attack-sim.clab.yaml   # Declarative Containerlab multi-zone topology
├── routage-init.sh        # IP addressing, FRR/static routing, and simulated services
├── purple-sim.sh          # End-to-end Purple Team kill chain, mirroring, & firewall validation
├── sim-p1-purple.pcap     # Captured network telemetry artifact from the attack simulation
└── README.md              # Lab documentation and reproduction guide
```

---

## Attack Scenario & MITRE ATT&CK Mapping

The simulation reproduces a **DMZ-to-Internal Lateral Pivot & Outbound C2** kill chain across four automated stages:

1. **Stage 1 — Multi-Port Reconnaissance (`TA0043` - Reconnaissance):** `ext-c2` probes exposed ports (`2222`, `8080`, `8443`, `9000`) on `dmz-app` (`10.20.2.10`) to identify reachable entry points (`8080/tcp open`).
2. **Stage 2 — Baseline Segmentation Validation (Pivot Blocked):** `edge-router` enforces a `DROP` / blackhole policy between `dmz-app` (`10.20.2.10`) and `corp-internal` (`10.20.3.10`), confirming that east-west lateral movement fails under hardened rules.
3. **Stage 3 — Lateral Pivot, C2 Beaconing & Exfiltration (`TA0008`, `TA0011`, `TA0010`):** Simulating an overly permissive firewall window, `dmz-app` pivots east-west to `corp-internal:9000`, initiates a periodic C2 beacon loop toward `ext-c2:4444`, and transfers a staged sample payload (`staging_sample.txt`).
4. **Stage 4 — Containment & Re-Enforcement:** `edge-router` re-applies inter-zone filtering to block both the lateral path (`10.20.2.10` $\rightarrow$ `10.20.3.10`) and outbound C2 channel (`10.20.2.10` $\rightarrow$ `10.20.1.10`).

---

## Quick Start

### Prerequisites
* Linux host (tested on Kali Linux) with **Docker** and **Containerlab** installed
* Optional: **VS Code** with the `srl-labs.vscode-containerlab` extension for **TopoViewer** visualization

### 1. Deploy the Topology
```bash
sudo containerlab deploy -t attack-sim.clab.yaml
sudo containerlab inspect -t attack-sim.clab.yaml
```

### 2. Initialize Routing & Simulated Services
```bash
chmod +x routage-init.sh
./routage-init.sh
```

### 3. Run the Purple Team Simulation & Capture PCAP
```bash
chmod +x purple-sim.sh
./purple-sim.sh
```
This mirrors traffic from `edge-router` (`eth1`–`eth3`) to `net-sensor` (`eth4`), executes all four kill-chain and firewall stages, and exports `sim-p1-purple.pcap` to the repository root for inspection in `tcpdump` or **Wireshark**.

### 4. Teardown & Cleanup
```bash
sudo containerlab destroy -t attack-sim.clab.yaml --cleanup
```

---

## Roadmap

* **Part 1 (Completed):** Lab-as-Code topology deployment, FRR routing, traffic mirroring (`tc mirred`), multi-stage attack simulation, and PCAP artifact collection.
* **Part 2 (Upcoming):** Full **Suricata / Zeek** detection engineering, custom rule tuning, automated alert-to-mitigation playbooks, and false-positive reduction.