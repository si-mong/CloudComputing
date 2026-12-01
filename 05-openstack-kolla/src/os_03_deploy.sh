#!/bin/bash
# Chapter 13 오픈스택 구축 - 3단계: 배포 (슬라이드 p24)
# bootstrap-servers -> prechecks -> deploy
# deploy 는 30분~1시간 소요. tmux 안에서 실행하는 것을 권장.
set -e
source /root/venv/bin/activate
cd /etc/kolla

LOG=/root/kolla-deploy-$(date +%Y%m%d-%H%M%S).log
exec > >(tee -a "$LOG") 2>&1
echo "로그: $LOG"

echo "###############################################################"
echo "# bootstrap-servers (도커 설치 및 호스트 준비)"
echo "###############################################################"
kolla-ansible bootstrap-servers -i ./all-in-one

echo
echo "###############################################################"
echo "# prechecks (배포 전 점검)"
echo "###############################################################"
kolla-ansible prechecks -i ./all-in-one --use-test-images

echo
echo "###############################################################"
echo "# deploy (30분~1시간 소요)"
echo "###############################################################"
date
kolla-ansible deploy -i ./all-in-one
date

echo
echo "3단계 완료. 다음: os_04_post.sh"
