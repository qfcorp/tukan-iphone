#!/bin/bash
# feth0 (192.168.88.2) hace de Wi-Fi sin internet; en0 del runner, con la ruta por defecto, hace de datos moviles.
# feth1 es el «cable»: lo que sale por feth0 se ve entrar ahi. La PC .10 y el router .1 se simulan con ARP fijo.
cd "$(dirname "$0")"; swift build -c release 2>&1 | tail -3; EXP="$(swift build -c release --show-bin-path)/exp"
sudo ifconfig feth0 create; sudo ifconfig feth1 create; sudo ifconfig feth0 peer feth1
sudo ifconfig feth1 up; sudo ifconfig feth0 inet 192.168.88.2/24 up; sleep 2
sudo arp -s 192.168.88.10 02:00:00:00:00:10 ifscope feth0; sudo arp -s 192.168.88.1 02:00:00:00:00:01 ifscope feth0
arp -an | grep 192.168.88
DEF=$(route -n get default | awk '/interface:/{print $2}'); echo "ruta por defecto: $DEF"
sudo route -n add -ifscope feth0 default 192.168.88.1
echo "=== tabla"; netstat -rn -f inet | grep -E "default|192.168.88" ; ifconfig feth0
ver() { echo "=== $1"; sudo tcpdump -n -l -i feth1 "not arp and not ip6 and not port 5353" > /tmp/w.txt 2>/dev/null & sudo tcpdump -n -l -i "$DEF" "net 192.168.88.0/24 or net 192.168.99.0/24" > /tmp/d.txt 2>/dev/null &
  sleep 3; eval "$2"; sleep 2; sudo pkill tcpdump; sleep 1
  echo "--- por el Wi-Fi sin internet"; cut -c1-110 /tmp/w.txt | sed 's/^[0-9:.]* //' | sort | uniq -c | head -30; echo "--- por la ruta por defecto (datos)"; cut -c1-110 /tmp/d.txt | sed 's/^[0-9:.]* //' | sort | uniq -c | head -30; }
ver "Sockets y NWConnection sueltos" "sudo $EXP sockets"
ver "HaishinKit 2.3.0" "sudo $EXP haishin"
sudo sh -c 'echo "192.168.88.10 pc-vmix-prueba.local" >> /etc/hosts'
ver "Nombre .local" "sudo $EXP nombre"
python3 -m venv /tmp/v && /tmp/v/bin/pip -q install scapy
cat > /tmp/entra.py <<'P'
from scapy.all import *
import subprocess
mac = subprocess.check_output("ifconfig feth0 | awk '/ether/{print $2}'", shell=True, text=True).strip()
for ip in ("192.168.88.10", "192.168.99.10"):
    e = Ether(src="02:00:00:00:00:01", dst=mac) / IP(src=ip, dst="192.168.88.2")
    sendp(e / TCP(sport=40001, dport=6400, flags="S", seq=1), iface="feth1", verbose=0)
    for p in (9601, 9602): sendp(e / UDP(sport=40002, dport=p) / b"hola", iface="feth1", verbose=0)
P
ver "Conexiones que entran (OMT, NDI, SRT Listener)" "sudo $EXP escucha & sleep 3; sudo /tmp/v/bin/python /tmp/entra.py; sleep 4"
echo FIN
