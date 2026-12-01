#!/bin/bash
# Chapter 13 오픈스택 구축 - 4단계: post-deploy + CLI + 데모 리소스
# 슬라이드 p25~p26 에 해당
#
# ★ 슬라이드와 다른 점 (arm64 대응)
#   init-runonce 가 받는 cirros 는 x86_64 용이라 이 환경에서는 부팅되지 않음.
#   → cirros aarch64 이미지를 따로 등록하고(hw_firmware_type=uefi) 그것으로 인스턴스 생성
set -e
source /root/venv/bin/activate
cd /etc/kolla

RELEASE="${KOLLA_RELEASE:-2026.1}"
# 외부망(= neutron_external_interface 가 붙은 호스트 전용 네트워크) 대역
EXT_CIDR="${EXT_CIDR:-192.168.128.0/24}"
EXT_START="${EXT_START:-192.168.128.150}"
EXT_END="${EXT_END:-192.168.128.199}"
EXT_GW="${EXT_GW:-192.168.128.1}"

echo "== openstack CLI 설치 (슬라이드 p25) =="
pip install python-openstackclient -c "https://releases.openstack.org/constraints/upper/$RELEASE"

echo
echo "== post-deploy =="
kolla-ansible post-deploy -i ./all-in-one

mkdir -p /root/.config/openstack
cp /etc/kolla/clouds.yaml /root/.config/openstack/
export OS_CLOUD=kolla-admin

echo
echo "== 서비스 목록 확인 (슬라이드 p25) =="
openstack service list

echo
echo "== 데모 리소스 생성 (슬라이드 p26) =="
EXT_NET_CIDR="$EXT_CIDR" \
EXT_NET_RANGE="start=$EXT_START,end=$EXT_END" \
EXT_NET_GATEWAY="$EXT_GW" \
/root/venv/share/kolla-ansible/init-runonce || echo "[경고] init-runonce 일부 실패 - 아래에서 개별 확인"

echo
echo "== flavor 목록 (슬라이드 p26) =="
openstack flavor list

echo
echo "== cirros aarch64 이미지 등록 (arm64 대응) =="
if [ ! -f /root/cirros-0.6.3-aarch64-disk.img ]; then
  curl -L -o /root/cirros-0.6.3-aarch64-disk.img \
    https://download.cirros-cloud.net/0.6.3/cirros-0.6.3-aarch64-disk.img
fi
ls -lh /root/cirros-0.6.3-aarch64-disk.img

openstack image show cirros-aarch64 >/dev/null 2>&1 || \
openstack image create cirros-aarch64 \
  --disk-format qcow2 --container-format bare --public \
  --property hw_firmware_type=uefi \
  --property hw_machine_type=virt \
  --property os_type=linux \
  --file /root/cirros-0.6.3-aarch64-disk.img

openstack image list

echo
echo "== 네트워크 / 서브넷 확인 =="
openstack network list
openstack subnet list

echo
echo "4단계 완료. 다음: os_05_instance.sh (인스턴스 생성)"
echo
echo "== 대시보드 접속 정보 (슬라이드 p28) =="
echo "URL : http://$(grep '^kolla_internal_vip_address' /etc/kolla/globals.yml | awk -F'"' '{print $2}')"
echo "ID  : admin"
echo -n "PW  : "; grep keystone_admin_password /etc/kolla/passwords.yml | awk '{print $2}'
