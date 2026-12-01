EDGE="clab-attack-sim-p1-edge-router"
SENSOR="clab-attack-sim-p1-net-sensor"
OUT_PCAP="./sim-p1-attack.pcap"

for iface in eth1 eth2 eth3; do
  sudo docker exec "$EDGE" tc qdisc add dev "$iface" handle ffff: ingress 2>/dev/null || true
  sudo docker exec "$EDGE" tc filter add dev "$iface" parent ffff: protocol all u32 match u32 0 0 action mirred egress mirror dev eth4 2>/dev/null || true
done

sudo docker exec -d "$SENSOR" sh -c 'tcpdump -i eth1 -U -w /tmp/sensor-attack.pcap >/dev/null 2>&1'
sleep 1

sudo docker exec clab-attack-sim-p1-ext-c2 nmap -sT -Pn -p 8080 10.20.2.10
sudo docker exec clab-attack-sim-p1-dmz-app curl -s -i --connect-timeout 2 http://10.20.3.10:9000 | head -n 5
sudo docker exec clab-attack-sim-p1-dmz-app nc -zv -w 2 10.20.1.10 4444

sleep 1
sudo docker exec "$SENSOR" sh -c 'kill -INT $(pidof tcpdump) 2>/dev/null || true'
sleep 1

sudo docker cp "$SENSOR:/tmp/sensor-attack.pcap" "$OUT_PCAP"
ls -lh "$OUT_PCAP"
sudo docker exec "$SENSOR" tcpdump -nn -r /tmp/sensor-attack.pcap | head -n 20