#!/bin/bash
# Chapter 15 연습문제 9-(d) 보완 : 외부 통신(NAT) 구성
#
# [트러블슈팅] 최초 시도에서는 교재/일반 자료대로 iptables 로 MASQUERADE 를 걸려 했으나
#   sudo: iptables: command not found
# Rocky Linux 10 은 iptables 바이너리를 더 이상 제공하지 않고 nftables + firewalld 만 사용한다.
# 따라서 firewalld 로 동일한 효과를 구성한다.
set -u
LOGDIR="${LOGDIR:-$PWD}"
LOGFILE="$LOGDIR/ch15-ex9d-$(date +%Y%m%d-%H%M%S).log"
exec > >(tee -a "$LOGFILE") 2>&1

sec() { echo; echo "=============================================================="; echo "## $*"; echo "=============================================================="; }
cmd() { echo; echo "[cmd] $*"; eval "$@" 2>&1; }

NIC="$(ip -o -4 route show default | awk '{print $5; exit}')"

sec "0. 문제 상황 확인 - Rocky 10 에는 iptables 가 없음"
cmd "which iptables || echo 'iptables: 설치되어 있지 않음'"
cmd "systemctl is-active firewalld"
cmd "nft list tables"
cmd "sysctl net.ipv4.ip_forward"

sec "1. firewalld 로 NAT 구성"
echo "[설명] br0(10.0.100.0/24) 를 trusted 존에 넣어 포워딩을 허용하고,"
echo "       외부 인터페이스가 속한 public 존에 masquerade 를 활성화한다."
cmd "firewall-cmd --get-active-zones"
cmd "firewall-cmd --zone=trusted --change-interface=br0"
cmd "firewall-cmd --zone=public --add-masquerade"
cmd "firewall-cmd --get-active-zones"
cmd "firewall-cmd --zone=public --query-masquerade"

sec "2. 네임스페이스 기본 게이트웨이 확인"
for ns in netns1 netns2 netns3; do
  cmd "ip netns exec $ns ip route"
done

sec "3. (d) 외부 통신 재확인"
for src in netns1 netns2 netns3; do
  echo
  echo "[cmd] ip netns exec $src ping -c 2 -W 2 8.8.8.8"
  ip netns exec "$src" ping -c 2 -W 2 8.8.8.8 2>&1 | tail -3
done

sec "4. 이름 해석(DNS) 포함 확인"
cmd "cat /etc/resolv.conf"
for src in netns1 netns2 netns3; do
  echo
  echo "[cmd] ip netns exec $src ping -c 2 -W 2 google.com"
  ip netns exec "$src" ping -c 2 -W 2 google.com 2>&1 | tail -3
done

sec "5. NAT 동작 확인 (변환 규칙)"
cmd "nft list table inet firewalld | grep -i masq | head -5"

echo
echo "완료. 로그: $LOGFILE"
