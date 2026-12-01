#!/bin/bash
# Ch15 랩 원복 스크립트 (재실행 전에 돌리면 깨끗한 상태에서 다시 시작 가능)
echo "[1/5] nginx 종료"
pkill -f "nginx: master" 2>/dev/null; sleep 1
echo "[2/5] 네트워크 네임스페이스 삭제"
ip netns del netns1 2>/dev/null
ip netns del netns2 2>/dev/null
echo "[3/5] 브리지/veth 삭제"
ip link del br0 2>/dev/null
ip link del brif1 2>/dev/null
ip link del brif2 2>/dev/null
ip link del veth1 2>/dev/null
ip link del veth2 2>/dev/null
echo "[4/5] 남은 상태 확인"
ip netns list
ip -br addr
echo "[5/5] 완료"
