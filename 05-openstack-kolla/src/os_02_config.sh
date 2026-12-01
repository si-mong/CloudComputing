#!/bin/bash
# Chapter 13 오픈스택 구축 - 2단계: globals.yml 작성 (슬라이드 p23)
# 사용법: os_02_config.sh <network_interface> <neutron_external_interface> [vip_address]
#   예:   os_02_config.sh enp0s1 enp0s2 192.168.64.250
#
# ★ 슬라이드와 다른 점 (arm64 대응) — 보고서에 명기
#   1) kolla_base_distro: 슬라이드는 "rocky" 지만, 2026.1 릴리즈의 aarch64 컨테이너
#      이미지는 quay.io 에 ubuntu-noble / debian-trixie 만 공개되어 있고
#      rocky-10-aarch64 는 없음 → "ubuntu" 사용
#      (확인: quay.io/openstack.kolla/nova-compute 태그 목록)
#      호스트 OS(Rocky 10)와 컨테이너 베이스 이미지는 서로 달라도 무방
#   2) openstack_tag_suffix: "-aarch64"  → aarch64 이미지를 받도록 지정
#   3) nova_compute_virt_type: "qemu"    → UTM(Apple Hypervisor) 게스트 안에는
#      /dev/kvm 이 없으므로 KVM 대신 QEMU 에뮬레이션 사용
set -e

NET_IF="$1"
EXT_IF="$2"
VIP="${3:-}"

if [ -z "$NET_IF" ] || [ -z "$EXT_IF" ]; then
  echo "사용법: $0 <network_interface> <neutron_external_interface> [vip]"
  echo "현재 인터페이스 목록:"; ip -br addr
  exit 1
fi

# VIP 자동 결정: network_interface 가 속한 서브넷의 .250
if [ -z "$VIP" ]; then
  BASE="$(ip -o -4 addr show dev "$NET_IF" | awk '{print $4}' | cut -d/ -f1 | cut -d. -f1-3)"
  VIP="$BASE.250"
fi

echo "network_interface          = $NET_IF"
echo "neutron_external_interface = $EXT_IF"
echo "kolla_internal_vip_address = $VIP"
echo
echo "== VIP 가 사용 중인지 확인 (응답이 없어야 정상) =="
ping -c 2 -W 1 "$VIP" && { echo "[error] $VIP 는 이미 사용 중입니다. 다른 주소를 지정하세요."; exit 1; } || echo "미사용 확인됨"

echo
echo "== globals.yml 작성 =="
cp /etc/kolla/globals.yml /etc/kolla/globals.yml.orig

cat >> /etc/kolla/globals.yml <<EOF

######################################################
# HW7 - arm64(UTM/QEMU) 환경 대응 설정
######################################################
kolla_base_distro: "ubuntu"
openstack_tag_suffix: "-aarch64"
network_interface: "$NET_IF"
neutron_external_interface: "$EXT_IF"
kolla_internal_vip_address: "$VIP"
nova_compute_virt_type: "qemu"
EOF

echo "--- 추가된 설정 ---"
tail -12 /etc/kolla/globals.yml

echo
echo "== glance CORS 설정 (슬라이드 p23) =="
mkdir -p /etc/kolla/config
cat > /etc/kolla/config/glance.conf <<EOF
[cors]
allowed_origin = http://$VIP
allow_headers = Content-Type,X-Auth-Token,X-CSRFToken,X-Image-Meta-Checksum,Content-MD5,X-OpenStack-Request-ID
EOF
cat /etc/kolla/config/glance.conf

echo
echo "== neutron_external_interface 에 IP 가 없어야 함 (슬라이드 p15) =="
ip -br addr show dev "$EXT_IF"
if ip -o -4 addr show dev "$EXT_IF" | grep -q inet; then
  echo "[경고] $EXT_IF 에 IPv4 주소가 있습니다. 제거합니다."
  nmcli con mod "$(nmcli -g GENERAL.CONNECTION dev show "$EXT_IF")" ipv4.method disabled ipv6.method ignore || true
  nmcli dev reapply "$EXT_IF" || nmcli con up "$(nmcli -g GENERAL.CONNECTION dev show "$EXT_IF")" || true
  ip -br addr show dev "$EXT_IF"
fi

echo
echo "2단계 완료. 다음: os_03_deploy.sh"
