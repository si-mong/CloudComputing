#!/bin/bash
# Cloud Computing HW7 - Lab (b) Chapter 15: Linux Container / Namespace
# 슬라이드 p11 ~ p67 수행 스크립트 (root 로 실행)
#
# 슬라이드와의 차이점 (보고서에 명기할 내용):
#  1) 호스트가 Apple Silicon(arm64) 이므로 VirtualBox 대신 UTM/QEMU aarch64 VM 사용
#  2) NIC 이름이 enp0s3/enp0s8 과 다를 수 있어 기본 경로 인터페이스를 자동 탐지
#  3) 2개 터미널(Terminal #1 / #2)이 필요한 실습은 자식 프로세스를 백그라운드로
#     띄워 네임스페이스를 유지한 상태에서 부모(=Terminal #2)에서 확인하는 방식으로 재현
#  4) p22 의 `mount -t proc none /proc` 은 호스트 마운트 네임스페이스에 영향을 주지 않도록
#     -m 을 함께 지정(unshare -mpf)하여 격리된 상태에서 수행

LOGDIR="${1:-/root/ch15-lab}"
mkdir -p "$LOGDIR"
LOGFILE="$LOGDIR/ch15-lab-$(date +%Y%m%d-%H%M%S).log"
exec > >(tee -a "$LOGFILE") 2>&1

sec() { echo; echo "=============================================================="; echo "## $*"; echo "=============================================================="; }
cmd() { echo; echo "[cmd] $*"; eval "$@" 2>&1; }

NIC="$(ip -o -4 route show default | awk '{print $5; exit}')"
HOSTIP="$(ip -o -4 addr show dev "$NIC" | awk '{print $4}' | cut -d/ -f1)"
if [ -z "$NIC" ] || [ -z "$HOSTIP" ]; then
  echo "[error] 기본 경로 인터페이스/IP 를 찾을 수 없습니다. 네트워크 설정을 확인하세요."
  echo "        ip -br addr 결과:"; ip -br addr
  exit 1
fi

sec "0. 실습 환경 확인"
cmd "cat /etc/redhat-release"
cmd "uname -m"
cmd "hostname"
cmd "ip -br addr"
echo
echo "[info] 기본 경로 인터페이스 = $NIC , 해당 인터페이스 IP = $HOSTIP"
echo "[info] 슬라이드의 enp0s3(=NAT) 역할에 해당합니다."

sec "0-1. 필요 패키지 설치 (strace, psmisc, net-tools, gcc, nginx)"
cat > /etc/yum.repos.d/nginx.repo <<'REPO'
[nginx]
name=nginx repo
baseurl=https://nginx.org/packages/centos/$releasever/$basearch/
gpgcheck=0
enabled=1
REPO
cmd "cat /etc/yum.repos.d/nginx.repo"
cmd "dnf install -y strace psmisc net-tools gcc nginx iproute procps-ng >/dev/null 2>&1; echo exit=\$?"
cmd "nginx -v"

# ---------------------------------------------------------------- p11 ~ p15
sec "1. 마운트(mount) 네임스페이스  [슬라이드 p11~p15]"
echo "[Terminal #2 기준] 부모 프로세스의 mount 네임스페이스"
cmd "readlink /proc/\$\$/ns/mnt"

echo
echo "--- Terminal #1 : sudo unshare -m /bin/bash 안에서 수행 ---"
unshare -m /bin/bash -c '
  echo "[cmd] readlink /proc/self/ns/mnt"
  readlink /proc/$$/ns/mnt
  echo "[cmd] mount | grep mnt"
  mount | grep " /mnt " || echo "(없음)"
  echo "[cmd] mount -n -t tmpfs tmpfs /mnt"
  mount -n -t tmpfs tmpfs /mnt
  echo "[cmd] mount | grep mnt"
  mount | grep " /mnt "
  echo "[cmd] cat /etc/hostname > /mnt/hostname ; cat /mnt/hostname"
  cat /etc/hostname > /mnt/hostname
  cat /mnt/hostname
  echo "[cmd] ls -l /mnt/"
  ls -l /mnt/
  touch /tmp/.ch15_mnt_ready
  sleep 8
' &
CHILD=$!
for i in $(seq 1 60); do [ -e /tmp/.ch15_mnt_ready ] && break; sleep 0.2; done

echo
echo "--- Terminal #2 : 같은 시점에 부모 네임스페이스에서 확인 ---"
cmd "mount | grep ' /mnt ' || echo '(없음)'"
cmd "ls -l /mnt/"
echo
echo "[결과] Terminal #1 에서 /mnt 에 tmpfs 를 마운트하고 파일을 만들었지만,"
echo "       Terminal #2(부모 네임스페이스)에서는 전혀 보이지 않음 → 마운트 포인트 분리 확인"
wait $CHILD 2>/dev/null
rm -f /tmp/.ch15_mnt_ready
echo
echo "[p15] exit 후 기본 네임스페이스 복귀 확인"
cmd "readlink /proc/\$\$/ns/mnt"

# ---------------------------------------------------------------- p16 ~ p18
sec "2. UTS 네임스페이스  [슬라이드 p16~p18]"
cmd "readlink /proc/\$\$/ns/uts"
cmd "hostname"

echo
echo "--- Terminal #1 : sudo unshare -u /bin/bash 안에서 호스트명 변경 ---"
unshare -u /bin/bash -c '
  echo "[cmd] hostname sandbox ; hostname"
  hostname sandbox
  hostname
  touch /tmp/.ch15_uts_ready
  sleep 6
' &
CHILD=$!
for i in $(seq 1 60); do [ -e /tmp/.ch15_uts_ready ] && break; sleep 0.2; done
echo
echo "--- Terminal #2 : 부모 네임스페이스의 호스트명은 그대로 ---"
cmd "hostname"
echo
echo "[결과] 컨테이너(자식 UTS 네임스페이스)는 독립된 호스트명 sandbox 를 가짐"
wait $CHILD 2>/dev/null
rm -f /tmp/.ch15_uts_ready

echo
echo "[p18] strace 로 unshare(CLONE_NEWUTS) 시스템 콜 호출 확인"
cmd "strace -s 2000 -f -e trace=unshare,execve unshare -u /bin/bash -c 'true' 2>&1 | grep -E 'unshare|execve' | head -8"

# ---------------------------------------------------------------- p19 ~ p22
sec "3. PID 네임스페이스  [슬라이드 p19~p22]"
cmd "echo \$\$"
echo
echo "--- unshare -pf : 새 PID 네임스페이스에서 bash 가 PID 1 이 됨 ---"
echo "    (슬라이드 p22 의 mount -t proc none /proc 을 안전하게 수행하기 위해 -m 추가)"
unshare -mpf /bin/bash -c '
  echo "[cmd] 현재 쉘의 PID 출력"
  echo $$
  echo "[cmd] ps -ef | head -n5        <- /proc 이 호스트 것이라 bash 가 PID 1 로 안 보임"
  ps -ef | head -n5
  echo "[cmd] mount -t proc none /proc"
  mount -t proc none /proc
  echo "[cmd] ps -ef | head -n5"
  ps -ef | head -n5
  echo "[cmd] pstree"
  pstree
'

# ---------------------------------------------------------------- p23 ~ p24
sec "4. PID 네임스페이스 - clone(CLONE_NEWPID) 프로그램  [슬라이드 p23~p24]"
cat > /root/pid_namespace.c <<'CSRC'
#define _GNU_SOURCE
#include <stdlib.h>
#include <stdio.h>
#include <signal.h>
#include <sched.h>
#include <unistd.h>
#include <sys/types.h>
#include <sys/wait.h>
static int childFunc(void *arg) {
    printf("New PID: %ld\n", (long)getpid());
    return 0;
}
static char child_stack[1024 * 1024];
int main(int argc, char *argv[]) {
    pid_t child_pid;
    child_pid = clone(childFunc, child_stack + (1024 * 1024),
                      CLONE_NEWPID | SIGCHLD, NULL);
    printf("PID: %ld\n", (long)child_pid);
    waitpid(child_pid, NULL, 0);
    exit(EXIT_SUCCESS);
}
CSRC
cmd "cat /root/pid_namespace.c"
cmd "gcc /root/pid_namespace.c -o /root/pid_namespace && echo 'compile ok'"
cmd "/root/pid_namespace"
echo
echo "[결과] 부모가 본 자식 PID 와, 자식이 새 PID 네임스페이스에서 본 자신의 PID(=1)가 다름"

# ---------------------------------------------------------------- p26 ~ p27
sec "5. IPC 네임스페이스  [슬라이드 p26~p27]"
cmd "pstree -S | head -20"
echo
echo "--- unshare -mipf : mount + IPC + PID 네임스페이스 동시 분리 ---"
unshare -mipf /bin/bash -c '
  echo "[cmd] readlink /proc/self/ns/ipc"
  readlink /proc/self/ns/ipc
  echo "[cmd] mount -t proc none /proc ; pstree -S"
  mount -t proc none /proc
  pstree -S
  echo "[cmd] ipcs -q"
  ipcs -q
'
echo "[참고] 호스트의 IPC 네임스페이스 ID"
cmd "readlink /proc/self/ns/ipc"

# ---------------------------------------------------------------- p28 ~ p36
sec "6. 네트워크 네임스페이스 기본  [슬라이드 p28~p36]"
# 이전 실행 잔여물 정리
ip netns del netns1 2>/dev/null
ip netns del netns2 2>/dev/null
ip link del br0 2>/dev/null
pkill -f "nginx: master" 2>/dev/null
sleep 1

cmd "ip link"
echo
echo "[p30] 새로운 네트워크 네임스페이스 생성"
cmd "ip netns add netns1"
cmd "ip netns"
cmd "ip netns exec netns1 ip link"
echo
echo "[p31] lo 가 DOWN 이라 통신 불가"
cmd "ip netns exec netns1 ping -c 1 -W 1 127.0.0.1 || true"
echo
echo "[p32] lo 활성화 후 통신 가능"
cmd "ip netns exec netns1 ip link set dev lo up"
cmd "ip netns exec netns1 ip link"
cmd "ip netns exec netns1 ping -c 3 127.0.0.1"
echo
echo "[p33~p36] nginx 를 netns1 에서 실행 → 루프백이 네임스페이스별로 독립임을 확인"
cmd "curl -s -m 2 127.0.0.1 >/dev/null; echo \"root ns curl exit=\$?\"  # 7 = 연결 실패"
cmd "ip netns exec netns1 curl -s -m 2 127.0.0.1 >/dev/null; echo \"netns1 curl exit=\$?\""
cmd "ip netns exec netns1 nginx"
sleep 1
cmd "ps -ef | grep nginx | grep -v grep"
cmd "ip netns exec netns1 ps -ef | grep nginx | grep -v grep"
echo
echo "[p35] 같은 127.0.0.1 이지만 netns1 에서만 응답"
cmd "curl -s -m 2 127.0.0.1 | head -5; echo \"root ns curl exit=\$?\""
cmd "ip netns exec netns1 curl -s -m 2 127.0.0.1 | head -8"
echo
echo "[p36] LISTEN 포트 비교"
cmd "ss -nat | grep LISTEN"
cmd "ip netns exec netns1 ss -nat | grep LISTEN"

# ---------------------------------------------------------------- p37 ~ p45
sec "7. veth 쌍으로 네임스페이스 연결  [슬라이드 p37~p45]"
cmd "ip link add veth1 type veth peer name veth2"
cmd "ip -br a"
echo
echo "[p39] veth1 을 netns1 으로 이동하고 IP 할당"
cmd "ip link set veth1 netns netns1"
cmd "ip -br a"
cmd "ip netns exec netns1 ip -br a"
cmd "ip a add 10.0.100.2/24 dev veth2"
cmd "ip netns exec netns1 ip a add 10.0.100.1/24 dev veth1"
echo
echo "[p40] 인터페이스 활성화"
cmd "ip link set dev veth2 up"
cmd "ip netns exec netns1 ip link set dev veth1 up"
cmd "ip -br a | grep veth2"
cmd "ip netns exec netns1 ip -br a | grep veth1"
echo
echo "[p41] 루트 네임스페이스 <-> netns1 통신 확인"
cmd "ping -c 2 10.0.100.1"
cmd "ip netns exec netns1 ping -c 2 10.0.100.2"
echo
echo "[p43~p44] netns2 생성 후 veth2 이동 (이동 시 DOWN + IP 삭제됨)"
cmd "ip netns add netns2"
cmd "ip netns list"
cmd "ip link set veth2 netns netns2"
cmd "ip -br a"
cmd "ip netns exec netns2 ip -br a"
cmd "ip netns exec netns2 ip a add 10.0.100.2/24 dev veth2"
cmd "ip netns exec netns2 ip link set dev veth2 up"
cmd "ip netns exec netns1 ip -br a"
cmd "ip netns exec netns2 ip -br a"
cmd "ip netns list"
echo
echo "[p45] 독립된 두 네임스페이스간 통신 확인"
cmd "ip netns exec netns1 ping -c 2 10.0.100.2"
cmd "ip netns exec netns2 ping -c 2 10.0.100.1"

# ---------------------------------------------------------------- p47 ~ p54
sec "8. 브리지(br0)를 통한 네임스페이스 연결  [슬라이드 p47~p54]"
echo "[p48] 기존 veth 삭제"
cmd "ip netns exec netns1 ip link delete veth1"
cmd "ip netns exec netns1 ip -br a"
cmd "ip netns exec netns2 ip -br a"
echo
echo "[p49] br0 생성 및 활성화 (DOWN -> UNKNOWN)"
cmd "ip link add br0 type bridge"
cmd "ip link show type bridge"
cmd "ip link set br0 up"
cmd "ip link show type bridge"
echo
echo "[p50] veth 쌍 2개 생성"
cmd "ip link add brif1 type veth peer name veth1"
cmd "ip link add brif2 type veth peer name veth2"
cmd "ip -br a"
echo
echo "[p51] 각 네임스페이스로 이동 + IP 할당 (아직 LOWERLAYERDOWN)"
cmd "ip link set veth1 netns netns1"
cmd "ip link set veth2 netns netns2"
cmd "ip netns exec netns1 ip a add 10.0.100.101/24 dev veth1"
cmd "ip netns exec netns2 ip a add 10.0.100.102/24 dev veth2"
cmd "ip netns exec netns1 ip link set dev veth1 up"
cmd "ip netns exec netns2 ip link set dev veth2 up"
cmd "ip netns exec netns1 ip -br a"
cmd "ip netns exec netns2 ip -br a"
echo
echo "[p52~p53] brif1/brif2 를 br0 에 연결 → LOWERLAYERDOWN 이 UP 으로 변경"
cmd "ip link set brif1 master br0"
cmd "ip link set brif2 master br0"
cmd "ip link set dev brif1 up"
cmd "ip link set dev brif2 up"
cmd "ip -br a"
cmd "ip netns exec netns1 ip -br a"
cmd "ip netns exec netns2 ip -br a"
cmd "bridge link show"
echo
echo "[p54] 브리지를 경유한 netns1 <-> netns2 통신"
cmd "ip netns exec netns1 ping -c 2 10.0.100.102"
cmd "ip netns exec netns2 ping -c 2 10.0.100.101"

# ---------------------------------------------------------------- p55 ~ p67
sec "9. 외부 통신과 라우팅  [슬라이드 p55~p67]"
echo "[p55] 호스트는 외부 통신 가능, 네임스페이스는 불가"
cmd "ping -c 2 8.8.8.8 || true"
cmd "ip netns exec netns1 ping -c 2 -W 1 8.8.8.8 || true"
cmd "ip netns exec netns2 ping -c 2 -W 1 8.8.8.8 || true"
echo
echo "[p56] 인터페이스 확인"
cmd "ip -br addr"
echo
echo "[p57] br0 에 IP 가 없어 루트 네임스페이스에서도 10.0.100.x 로 통신 불가"
cmd "ping -c 2 -W 1 10.0.100.101 || true"
cmd "ping -c 2 -W 1 10.0.100.102 || true"
cmd "ip netns exec netns1 ping -c 2 -W 1 $HOSTIP || true"
cmd "ip netns exec netns2 ping -c 2 -W 1 $HOSTIP || true"
echo
echo "[p58] 라우팅 테이블 확인"
cmd "route"
echo
echo "[p59] br0 에 10.0.100.1/24 할당 → 라우팅 정보 추가"
cmd "ip addr add 10.0.100.1/24 brd 10.0.100.255 dev br0"
cmd "route"
echo
echo "[p60] 루트 네임스페이스 -> 각 네임스페이스 통신 성공"
cmd "ping -c 2 10.0.100.1"
cmd "ping -c 2 10.0.100.101"
cmd "ping -c 2 10.0.100.102"
echo
echo "[p62] 반대 방향(네임스페이스 -> 호스트 $HOSTIP)은 아직 불가"
cmd "ip netns exec netns1 ping -c 2 -W 1 $HOSTIP || true"
cmd "ip netns exec netns2 ping -c 2 -W 1 $HOSTIP || true"
echo
echo "[p63~p64] 각 네임스페이스에 호스트 네트워크로 가는 라우팅 추가"
HOSTNET="$(ip -o -4 route show dev "$NIC" scope link | awk '{print $1; exit}')"
echo "[info] 호스트 네트워크 = $HOSTNET (슬라이드의 10.0.2.0/24 에 해당)"
cmd "ip netns exec netns1 route"
cmd "ip netns exec netns1 ip route add $HOSTNET dev veth1"
cmd "ip netns exec netns1 route"
cmd "ip netns exec netns2 route"
cmd "ip netns exec netns2 ip route add $HOSTNET dev veth2"
cmd "ip netns exec netns2 route"
echo
echo "[p65] 네임스페이스 -> 호스트 통신 성공"
cmd "ip netns exec netns1 ping -c 2 $HOSTIP"
cmd "ip netns exec netns2 ping -c 2 $HOSTIP"
echo
echo "[p66] 다만 외부(8.8.8.8)와는 여전히 단절 — 기본 게이트웨이가 없음"
cmd "ip netns exec netns1 ping -c 2 -W 1 8.8.8.8 || true"
cmd "ip netns exec netns2 ping -c 2 -W 1 8.8.8.8 || true"
echo
echo "[p67~p69] 기본 게이트웨이 정보 확인"
cmd "route"
cmd "route -n"
cmd "ip netns exec netns1 route"
cmd "ip netns exec netns2 route"

sec "10. 최종 상태 요약"
cmd "ip netns list"
cmd "ip -br addr"
cmd "bridge link show"
echo
echo "실습 완료. 로그: $LOGDIR"
