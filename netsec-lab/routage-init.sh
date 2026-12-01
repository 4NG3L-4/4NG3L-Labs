#!/usr/bin/env bash
set -euo pipefail

EDGE="clab-attack-sim-p1-edge-router"
C2="clab-attack-sim-p1-ext-c2"
DMZ="clab-attack-sim-p1-dmz-app"
CORP="clab-attack-sim-p1-corp-internal"

echo "[*] 1. IP Forwarding & FRR on edge-router..."
sudo docker exec "$EDGE" sysctl -w net.ipv4.ip_forward=1 >/dev/null
sudo docker exec "$EDGE" /usr/lib/frr/frrinit.sh start >/dev/null

echo "[*] 2. IP addr on edge-router..."
sudo docker exec "$EDGE" ip addr replace 10.20.1.1/24 dev eth1
sudo docker exec "$EDGE" ip addr replace 10.20.2.1/24 dev eth2
sudo docker exec "$EDGE" ip addr replace 10.20.3.1/24 dev eth3

echo "[*] 3. Config ext-c2 (10.20.1.10) + listener C2 (4444)..."
sudo docker exec "$C2" ip addr replace 10.20.1.10/24 dev eth1
sudo docker exec "$C2" ip route replace 10.20.2.0/24 via 10.20.1.1
sudo docker exec "$C2" ip route replace 10.20.3.0/24 via 10.20.1.1
sudo docker exec -d "$C2" nc -lk -p 4444

echo "[*] 4. Config dmz-app (10.20.2.10) + HTTP serv (8080)..."
sudo docker exec "$DMZ" ip addr replace 10.20.2.10/24 dev eth1
sudo docker exec "$DMZ" ip route replace 10.20.1.0/24 via 10.20.2.1
sudo docker exec "$DMZ" ip route replace 10.20.3.0/24 via 10.20.2.1
sudo docker exec -d "$DMZ" python3 -m http.server 8080 --bind 10.20.2.10

echo "[*] 5. Config corp-internal (10.20.3.10) + internal serv (9000)..."
sudo docker exec "$CORP" ip addr replace 10.20.3.10/24 dev eth1
sudo docker exec "$CORP" ip route replace 10.20.1.0/24 via 10.20.3.1
sudo docker exec "$CORP" ip route replace 10.20.2.0/24 via 10.20.3.1
sudo docker exec -d "$CORP" python3 -m http.server 9000 --bind 10.20.3.10

echo "[+] READY"