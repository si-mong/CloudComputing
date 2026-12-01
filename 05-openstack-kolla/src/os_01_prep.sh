#!/bin/bash
# Chapter 13 오픈스택 구축 - 1단계: 호스트 준비 + kolla-ansible 설치
# 슬라이드 p16~p21 에 해당 (root 로 실행)
set -e

RELEASE="${KOLLA_RELEASE:-2026.1}"

echo "###############################################################"
echo "# 1단계: 호스트 준비 및 kolla-ansible 설치 (release=$RELEASE)"
echo "###############################################################"

echo "== 환경 확인 =="
cat /etc/redhat-release
uname -m
hostname
ip -br addr

echo
echo "== 호스트명 설정 (슬라이드 p13) =="
hostnamectl set-hostname openstack
cat /etc/hostname

echo
echo "== 기본 패키지 설치 =="
dnf install -y git python3-pip python3-devel libffi-devel gcc openssl-devel \
    python3-libselinux net-tools tmux

echo
echo "== SELinux permissive 전환 (kolla 권장) =="
setenforce 0 || true
sed -i 's/^SELINUX=enforcing/SELINUX=permissive/' /etc/selinux/config || true
getenforce

echo
echo "== firewalld 중지 (kolla 권장) =="
systemctl stop firewalld 2>/dev/null || true
systemctl disable firewalld 2>/dev/null || true

echo
echo "== 파이썬 가상환경 생성 (슬라이드 p20) =="
python3 -m venv /root/venv
source /root/venv/bin/activate
pip install -U pip wheel

echo
echo "== kolla-ansible 설치 (슬라이드 p21) =="
pip install "git+https://opendev.org/openstack/kolla-ansible@stable/$RELEASE"

mkdir -p /etc/kolla
cp -r /root/venv/share/kolla-ansible/etc_examples/kolla/* /etc/kolla
cp /root/venv/share/kolla-ansible/ansible/inventory/all-in-one /etc/kolla
ls -l /etc/kolla

echo
echo "== ansible 등 의존성 설치 =="
kolla-ansible install-deps

echo
echo "== 비밀번호 생성 (슬라이드 p22) =="
kolla-genpwd
grep keystone_admin_password /etc/kolla/passwords.yml

echo
echo "1단계 완료. 다음: os_02_config.sh <network_interface> <neutron_external_interface>"
