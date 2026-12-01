#!/bin/bash
# Ch15 캡처용 - 화면 단위로 끊어서 실행한다.
# 각 단계가 끝나면 멈추므로 스크린샷을 찍고 Enter 를 누르면 다음으로 넘어간다.
# 실행:  sudo bash ch15_demo.sh
set -u

step() {
  echo
  echo "─────────── 스크린샷 찍고 Enter ───────────"
  read -r _ < /dev/tty
  clear
  echo "##### $* #####"
  echo
}

# 깨끗한 상태에서 시작
ip netns del netns1 2>/dev/null; ip netns del netns2 2>/dev/null; ip netns del netns3 2>/dev/null
ip link del br0 2>/dev/null; ip link del brif1 2>/dev/null; ip link del brif2 2>/dev/null
ip link del brif3 2>/dev/null; ip link del veth1 2>/dev/null; ip link del veth2 2>/dev/null
pkill -f "nginx: master" 2>/dev/null
sleep 1
clear

echo "##### [1/10] 실습 환경 + 마운트 네임스페이스 (p11~p15) #####"
echo
cat /etc/redhat-release; uname -m
echo "$ readlink /proc/\$\$/ns/mnt   (부모)"; readlink /proc/$$/ns/mnt
echo
echo "$ unshare -m /bin/bash  → 자식 네임스페이스에서 /mnt 에 tmpfs 마운트"
unshare -m /bin/bash -c '
  echo "  (자식) readlink /proc/self/ns/mnt : $(readlink /proc/$$/ns/mnt)"
  mount -n -t tmpfs tmpfs /mnt
  echo "  (자식) mount | grep /mnt :"; mount | grep " /mnt "
  echo "hello-namespace" > /mnt/test.txt
  echo "  (자식) ls -l /mnt :"; ls -l /mnt/
'
echo
echo "$ (부모) mount | grep /mnt  →  아래가 비어 있으면 분리 성공"
mount | grep " /mnt " || echo "  (없음)"
echo "$ (부모) ls -l /mnt :"; ls -l /mnt/

step "[2/10] UTS 네임스페이스 (p16~p18)"
echo "$ hostname   (부모)"; hostname
echo
echo "$ unshare -u /bin/bash  → 자식에서 호스트명 변경"
unshare -u /bin/bash -c 'hostname sandbox; echo "  (자식) hostname : $(hostname)"'
echo
echo "$ hostname   (부모, 그대로)"; hostname
echo
echo "$ strace 로 시스템 콜 확인"
strace -f -e trace=unshare unshare -u /bin/bash -c true 2>&1 | grep unshare | head -3

step "[3/10] PID 네임스페이스 (p19~p22)"
echo "$ echo \$\$   (부모)"; echo $$
echo
echo "$ unshare -mpf /bin/bash"
unshare -mpf /bin/bash -c '
  echo "  (자식) echo \$\$ : $$"
  echo "  (자식) ps -ef | head -3   ← /proc 이 호스트 것이라 1번으로 안 보임"
  ps -ef | head -3
  mount -t proc none /proc
  echo "  (자식) mount -t proc none /proc 후 ps -ef | head -3"
  ps -ef | head -3
  echo "  (자식) pstree :"; pstree
'

step "[4/10] clone(CLONE_NEWPID) 프로그램 (p23~p24)"
echo "$ cat /root/pid_namespace.c  (핵심 부분)"
sed -n '9,24p' /root/pid_namespace.c
echo
echo "$ gcc pid_namespace.c -o pid_namespace && ./pid_namespace"
/root/pid_namespace

step "[5/10] IPC 네임스페이스 (p26~p27)"
echo "$ readlink /proc/self/ns/ipc   (부모)"; readlink /proc/self/ns/ipc
echo
echo "$ unshare -mipf /bin/bash"
unshare -mipf /bin/bash -c '
  echo "  (자식) readlink /proc/self/ns/ipc : $(readlink /proc/self/ns/ipc)"
  mount -t proc none /proc
  echo "  (자식) pstree -S :"; pstree -S
  echo "  (자식) ipcs -q :"; ipcs -q
'

step "[6/10] 네트워크 네임스페이스와 nginx (p28~p36)"
ip netns add netns1
ip netns exec netns1 ip link set dev lo up
echo "$ ip netns add netns1 ; ip netns exec netns1 ip link set dev lo up"
echo "$ ip netns list"; ip netns list
echo
ip netns exec netns1 nginx
sleep 1
echo "$ ip netns exec netns1 nginx   → netns1 안에서만 nginx 실행"
echo
echo "$ curl 127.0.0.1               (루트 네임스페이스)"
curl -s -m 2 127.0.0.1 | head -3 || echo "  연결 실패 (정상)"
echo "$ ip netns exec netns1 curl 127.0.0.1"
ip netns exec netns1 curl -s -m 2 127.0.0.1 | head -5
echo
echo "$ ss -nat | grep LISTEN                      (루트)"; ss -nat | grep LISTEN
echo "$ ip netns exec netns1 ss -nat | grep LISTEN (netns1)"; ip netns exec netns1 ss -nat | grep LISTEN

step "[7/10] veth 쌍으로 네임스페이스 연결 (p37~p45)"
ip link add veth1 type veth peer name veth2
ip link set veth1 netns netns1
ip a add 10.0.100.2/24 dev veth2
ip netns exec netns1 ip a add 10.0.100.1/24 dev veth1
ip link set dev veth2 up
ip netns exec netns1 ip link set dev veth1 up
echo "$ ip link add veth1 type veth peer name veth2"
echo "$ ip link set veth1 netns netns1  +  양쪽 IP 할당 및 활성화"
echo
echo "$ ip -br a | grep veth"; ip -br a | grep veth
echo "$ ip netns exec netns1 ip -br a"; ip netns exec netns1 ip -br a
echo
echo "$ ping -c 2 10.0.100.1   (루트 → netns1)"
ping -c 2 10.0.100.1 | tail -3
echo "$ ip netns exec netns1 ping -c 2 10.0.100.2   (netns1 → 루트)"
ip netns exec netns1 ping -c 2 10.0.100.2 | tail -3

step "[8/10] 브리지(br0)를 통한 연결 (p47~p54)"
ip netns exec netns1 ip link delete veth1 2>/dev/null
ip netns add netns2
ip link add br0 type bridge && ip link set br0 up
ip link add brif1 type veth peer name veth1
ip link add brif2 type veth peer name veth2
ip link set veth1 netns netns1
ip link set veth2 netns netns2
ip netns exec netns1 ip a add 10.0.100.101/24 dev veth1
ip netns exec netns2 ip a add 10.0.100.102/24 dev veth2
ip netns exec netns1 ip link set dev veth1 up
ip netns exec netns2 ip link set dev veth2 up
echo "$ br0 생성 + brif1/brif2 veth 쌍 생성 + netns1/netns2 로 이동"
echo "$ ip netns exec netns1 ip -br a   (브리지 연결 전)"
ip netns exec netns1 ip -br a | grep veth1
echo "   ↑ LOWERLAYERDOWN : 상대쪽이 아직 브리지에 붙지 않음"
echo
ip link set brif1 master br0; ip link set brif2 master br0
ip link set dev brif1 up; ip link set dev brif2 up
sleep 1
echo "$ ip link set brifN master br0 && ip link set dev brifN up"
echo "$ ip netns exec netns1 ip -br a   (연결 후)"; ip netns exec netns1 ip -br a | grep veth1
echo "$ ip netns exec netns2 ip -br a"; ip netns exec netns2 ip -br a | grep veth2
echo "$ bridge link show"; bridge link show
echo
echo "$ ip netns exec netns1 ping -c 2 10.0.100.102"
ip netns exec netns1 ping -c 2 10.0.100.102 | tail -3

step "[9/10] 외부 통신과 라우팅 (p55~p67)"
echo "$ ping -c 2 8.8.8.8                        (호스트)"; ping -c 2 8.8.8.8 | tail -2
echo "$ ip netns exec netns1 ping -c 2 8.8.8.8   (netns1)"
ip netns exec netns1 ping -c 2 -W 1 8.8.8.8 2>&1 | tail -2
echo
echo "$ ping -c 2 10.0.100.101   (br0 에 IP 없음)"
ping -c 2 -W 1 10.0.100.101 2>&1 | tail -2
echo
ip addr add 10.0.100.1/24 brd 10.0.100.255 dev br0
echo "$ ip addr add 10.0.100.1/24 brd 10.0.100.255 dev br0"
echo "$ route"; route -n | head -8
echo
echo "$ ping -c 2 10.0.100.101   (br0 에 IP 할당 후)"
ping -c 2 10.0.100.101 | tail -3

step "[10/10] 연습문제 9 - 그림 15.12 구성 및 (a)~(d)"
ip netns add netns3
ip link add brif3 type veth peer name veth3
ip link set veth3 netns netns3
ip netns exec netns3 ip a add 10.0.100.103/24 dev veth3
ip link set brif3 master br0; ip link set dev brif3 up
ip netns exec netns3 ip link set dev veth3 up
for ns in netns1 netns2 netns3; do ip netns exec $ns ip route add default via 10.0.100.1 2>/dev/null; done
sysctl -wq net.ipv4.ip_forward=1
firewall-cmd --zone=trusted --change-interface=br0 >/dev/null 2>&1
firewall-cmd --zone=public --add-masquerade >/dev/null 2>&1
echo "$ netns3 추가 + brif3 를 br0 에 연결 + 기본 게이트웨이/NAT 구성"
echo "$ ip netns list"; ip netns list
echo
echo "(a) netns 간 통신"
echo "  netns1 → 10.0.100.102 : $(ip netns exec netns1 ping -c1 -W1 10.0.100.102 >/dev/null 2>&1 && echo 성공 || echo 실패)"
echo "  netns1 → 10.0.100.103 : $(ip netns exec netns1 ping -c1 -W1 10.0.100.103 >/dev/null 2>&1 && echo 성공 || echo 실패)"
echo "  netns3 → 10.0.100.101 : $(ip netns exec netns3 ping -c1 -W1 10.0.100.101 >/dev/null 2>&1 && echo 성공 || echo 실패)"
echo "(b) netns → 루트(br0 10.0.100.1)"
for ns in netns1 netns2 netns3; do
  echo "  $ns → 10.0.100.1 : $(ip netns exec $ns ping -c1 -W1 10.0.100.1 >/dev/null 2>&1 && echo 성공 || echo 실패)"
done
echo "(c) 루트 → netns"
for ip in 10.0.100.101 10.0.100.102 10.0.100.103; do
  echo "  루트 → $ip : $(ping -c1 -W1 $ip >/dev/null 2>&1 && echo 성공 || echo 실패)"
done
echo "(d) netns → google.com"
for ns in netns1 netns2 netns3; do
  echo "  $ns → google.com : $(ip netns exec $ns ping -c1 -W3 google.com >/dev/null 2>&1 && echo 성공 || echo 실패)"
done

echo
echo "─────────── 마지막 화면입니다. 스크린샷 찍고 Enter ───────────"
read -r _ < /dev/tty
echo "완료"
