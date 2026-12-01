#!/bin/bash
# Chapter 15 연습문제 9 - 그림 15.12 와 같은 네트워크 환경 구성
#
# 그림 15.12 목표 구성
#   루트 네임스페이스 : br0 = 10.0.100.1, brif1/brif2/brif3 가 br0 에 연결 (모두 UP)
#   netns1 : lo UP,   veth1 = 10.0.100.101 (UP)
#   netns2 : lo DOWN, veth2 = 10.0.100.102 (UP)
#   netns3 : lo DOWN, veth3 = 10.0.100.103 (DOWN)   <- 그림에서 회색(Link DOWN)
#
# 이어서 (a)~(d) 통신 확인
set -u
LOGDIR=/root/ch15-lab
mkdir -p "$LOGDIR"
LOGFILE="$LOGDIR/ch15-ex9-$(date +%Y%m%d-%H%M%S).log"
exec > >(tee -a "$LOGFILE") 2>&1

sec() { echo; echo "=============================================================="; echo "## $*"; echo "=============================================================="; }
cmd() { echo; echo "[cmd] $*"; eval "$@" 2>&1; }

NIC="$(ip -o -4 route show default | awk '{print $5; exit}')"

sec "0. 현재 상태 (연습문제 시작 전 = 본 실습 p67 종료 시점)"
cmd "ip netns list"
cmd "ip -br addr"

# ---------------------------------------------------------------------------
sec "1. netns3 추가하여 그림 15.12 구성 완성"
ip netns del netns3 2>/dev/null
ip link del brif3 2>/dev/null

cmd "ip netns add netns3"
cmd "ip link add brif3 type veth peer name veth3"
cmd "ip link set veth3 netns netns3"
cmd "ip netns exec netns3 ip a add 10.0.100.103/24 dev veth3"
echo
echo "[주의] 그림 15.12 에서 veth3 와 netns3 의 lo 는 회색(Link DOWN) 으로 표시되어 있으므로"
echo "       veth3 는 활성화하지 않는다. brif3 는 검은색(UP) 이므로 br0 에 연결 후 활성화한다."
cmd "ip link set brif3 master br0"
cmd "ip link set dev brif3 up"

echo
echo "-- 구성 결과 --"
cmd "ip netns list"
cmd "ip -br addr"
cmd "bridge link show"
cmd "ip netns exec netns1 ip -br addr"
cmd "ip netns exec netns2 ip -br addr"
cmd "ip netns exec netns3 ip -br addr"

# ---------------------------------------------------------------------------
sec "2-(a) netns1, netns2, netns3 간 통신 확인"
for src in netns1 netns2 netns3; do
  for dstip in 10.0.100.101 10.0.100.102 10.0.100.103; do
    echo
    echo "[cmd] ip netns exec $src ping -c 2 -W 1 $dstip"
    ip netns exec "$src" ping -c 2 -W 1 "$dstip" 2>&1 | tail -3
  done
done
echo
echo "[결과] netns1 <-> netns2 는 br0 를 통해 통신 가능."
echo "       netns3 는 veth3 가 DOWN 이라 자기 자신(10.0.100.103) 포함 모든 통신 불가."

sec "2-(b) netns1, netns2, netns3 -> 루트 네트워크 네임스페이스"
for src in netns1 netns2 netns3; do
  echo
  echo "[cmd] ip netns exec $src ping -c 2 -W 1 10.0.100.1   (br0)"
  ip netns exec "$src" ping -c 2 -W 1 10.0.100.1 2>&1 | tail -3
done

sec "2-(c) 루트 네트워크 네임스페이스 -> netns1, netns2, netns3"
for dstip in 10.0.100.101 10.0.100.102 10.0.100.103; do
  echo
  echo "[cmd] ping -c 2 -W 1 $dstip"
  ping -c 2 -W 1 "$dstip" 2>&1 | tail -3
done

sec "2-(d) netns1, netns2, netns3 -> google.com"
for src in netns1 netns2 netns3; do
  echo
  echo "[cmd] ip netns exec $src ping -c 2 -W 2 google.com"
  ip netns exec "$src" ping -c 2 -W 2 google.com 2>&1 | tail -3
done
echo
echo "[결과] 각 네임스페이스에 기본 게이트웨이가 없고 루트 네임스페이스에 NAT 설정이 없어"
echo "       외부 통신 불가. 그림 15.12 의 NAT 경로를 구성해야 가능해진다. (아래 4단계)"

# ---------------------------------------------------------------------------
sec "3. veth3 활성화 후 재확인 (netns3 가 통신 가능해지는지)"
cmd "ip netns exec netns3 ip link set dev veth3 up"
cmd "ip netns exec netns3 ip -br addr"
for src in netns1 netns2; do
  echo
  echo "[cmd] ip netns exec $src ping -c 2 -W 1 10.0.100.103"
  ip netns exec "$src" ping -c 2 -W 1 10.0.100.103 2>&1 | tail -3
done
echo
echo "[cmd] ip netns exec netns3 ping -c 2 -W 1 10.0.100.1"
ip netns exec netns3 ping -c 2 -W 1 10.0.100.1 2>&1 | tail -3
echo
echo "[결과] veth3 를 UP 시키면 brif3-br0 경로가 살아나 netns3 도 정상 통신."
echo "       즉 그림에서 veth3 가 회색이었던 것이 netns3 통신 불가의 원인이었다."

# ---------------------------------------------------------------------------
sec "4. (d) 해결 - 기본 게이트웨이 + NAT 구성으로 외부 통신 가능하게 만들기"
echo "[설명] 그림 15.12 의 루트 네임스페이스는 NAT 를 통해 외부(www)와 연결된다."
echo "       이를 재현하려면 (1) 각 netns 에 기본 게이트웨이(br0) 지정,"
echo "       (2) 호스트 IP 포워딩 활성화, (3) 외부 인터페이스($NIC)에 MASQUERADE 적용이 필요하다."

for ns in netns1 netns2 netns3; do
  cmd "ip netns exec $ns ip route add default via 10.0.100.1"
done
cmd "sysctl -w net.ipv4.ip_forward=1"
cmd "iptables -t nat -C POSTROUTING -s 10.0.100.0/24 -o $NIC -j MASQUERADE 2>/dev/null || iptables -t nat -A POSTROUTING -s 10.0.100.0/24 -o $NIC -j MASQUERADE"
cmd "iptables -t nat -L POSTROUTING -n -v | head -5"

echo
echo "-- 외부 통신 재확인 --"
for src in netns1 netns2 netns3; do
  echo
  echo "[cmd] ip netns exec $src ping -c 2 -W 2 8.8.8.8"
  ip netns exec "$src" ping -c 2 -W 2 8.8.8.8 2>&1 | tail -3
  echo "[cmd] ip netns exec $src ping -c 2 -W 2 google.com"
  ip netns exec "$src" ping -c 2 -W 2 google.com 2>&1 | tail -3
done

sec "5. 최종 상태"
cmd "ip netns list"
cmd "ip -br addr"
cmd "bridge link show"
for ns in netns1 netns2 netns3; do
  cmd "ip netns exec $ns ip -br addr"
  cmd "ip netns exec $ns ip route"
done

echo
echo "연습문제 9 수행 완료. 로그: $LOGFILE"
