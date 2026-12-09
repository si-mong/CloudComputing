# 06. 리눅스 네임스페이스

> 교재 14~15장 · 공통 환경은 [docs/environment.md](../docs/environment.md)

컨테이너를 쓰기 전에, 컨테이너를 이루는 **격리를 직접 만들어 본다.** 그 다음 Docker 로 넘어간다.

## 네임스페이스 실습

`src/ch15_demo.sh` 가 아래 10단계를 화면 단위로 끊어 실행한다.

| | 내용 |
| --- | --- |
| 1 | 마운트 네임스페이스 — 자식에서 `/mnt` 에 tmpfs 를 올려도 부모에 안 보인다 |
| 2 | UTS 네임스페이스 — 자식에서 호스트명을 바꿔도 부모는 그대로 |
| 3 | PID 네임스페이스 — `/proc` 를 다시 마운트해야 1번 프로세스가 보인다 |
| 4 | `clone(CLONE_NEWPID)` 를 C 로 직접 호출 |
| 5 | IPC 네임스페이스 |
| 6 | 네트워크 네임스페이스 — `netns1` 안에서만 nginx 가 응답한다 |
| 7 | veth 쌍으로 루트 ↔ `netns1` 연결 |
| 8 | 브리지(`br0`)로 `netns1` ↔ `netns2` 연결 |
| 9 | `br0` 에 IP 를 주고 라우팅 |
| 10 | 연습문제 9 — 네임스페이스 3개 구성과 외부 통신 |

실행:

```bash
sudo bash src/ch15_demo.sh
```

### 눈여겨볼 지점

- **3번** — `unshare -mpf` 직후 `ps -ef` 를 하면 호스트의 프로세스가 그대로 보인다. `/proc` 가 아직 호스트 것이기 때문이다. `mount -t proc none /proc` 후에야 격리가 보인다
- **8번** — 브리지에 붙기 전 `veth1` 은 `LOWERLAYERDOWN` 이다. 랜선 한쪽 끝이 어디에도 안 꽂힌 상태
- **9번** — `br0` 에 IP 가 없으면 루트에서 네임스페이스로 ping 이 안 간다. 스위치에 관리 IP 를 주는 것과 같다

## 트러블슈팅

### `iptables: command not found`

연습문제 9-(d) 의 외부 통신(NAT)을 교재대로 `iptables` 로 구성하려 했으나:

```
sudo: iptables: command not found
```

**Rocky Linux 10 은 `iptables` 바이너리를 더 이상 제공하지 않는다.** nftables + firewalld 만 쓴다.

`src/ch15_ex9_nat.sh` 가 firewalld 로 같은 효과를 구성한다.

```bash
firewall-cmd --zone=trusted --change-interface=br0   # 포워딩 허용
firewall-cmd --zone=public  --add-masquerade         # NAT
```

## Docker

| | 내용 |
| --- | --- |
| 설치 | 공식 저장소 추가 → Docker Engine 설치 |
| 이미지 | 탐색, pull, 목록 확인 |
| 컨테이너 | 생성 / 실행 / 중지 / 내부 접속 — ID 와 이름 양쪽으로 |
| 이식 | `export` → tar → `import` → 실행 |

앞의 네임스페이스 실습에서 손으로 하던 것을 Docker 가 한 번에 해준다는 점을 비교해 보면 좋다.

Dockerfile·리소스 제한·Compose 까지 다룬 본격적인 Docker 실습은 [07. Docker](../07-docker/) 에 따로 두었다.

## 파일

| 파일 | 내용 |
| --- | --- |
| [`src/ch15_lab.sh`](src/ch15_lab.sh) | 슬라이드 p11~p67 전 과정을 로그로 남기며 수행 |
| [`src/ch15_demo.sh`](src/ch15_demo.sh) | 같은 내용을 10단계로 끊어 화면 단위로 보여준다 |
| [`src/ch15_ex9.sh`](src/ch15_ex9.sh) | 연습문제 9 — 그림 15.12 구성과 (a)~(d) 확인 |
| [`src/ch15_ex9_nat.sh`](src/ch15_ex9_nat.sh) | (d) 외부 통신. firewalld 로 NAT 구성 |
| [`src/ch15_cleanup.sh`](src/ch15_cleanup.sh) | 네임스페이스·브리지·veth 원복. 재실행 전에 돌린다 |
| [`src/pid_namespace.c`](src/pid_namespace.c) | `clone(CLONE_NEWPID)` 직접 호출 |

`ch15_lab.sh` 머리말에 슬라이드와 다르게 한 네 가지를 적어 두었다.

1. Apple Silicon 이라 VirtualBox 대신 UTM/QEMU aarch64 VM 사용
2. NIC 이름이 `enp0s3`/`enp0s8` 과 달라 기본 경로 인터페이스를 **자동 탐지**
3. 터미널 2개가 필요한 실습은 자식 프로세스를 백그라운드로 띄워 재현
4. p22 의 `mount -t proc none /proc` 은 호스트에 영향을 주지 않도록 `unshare -mpf` 로 수행

## 실행 결과

![`unshare -mpf` 로 분리한 네임스페이스. `/proc` 재마운트 후 `pstree` 와 IPC 가 분리된다](images/01_namespace_unshare.png)

*`unshare -mpf` 로 분리한 네임스페이스. `/proc` 재마운트 후 `pstree` 와 IPC 가 분리된다*

![br0 로 네임스페이스끼리는 통신되지만 외부로는 나가지 못한다](images/02_netns_bridge_no_external.png)

*br0 로 네임스페이스끼리는 통신되지만 외부로는 나가지 못한다*

![firewalld masquerade 를 걸자 세 네임스페이스 모두 외부와 통신된다](images/03_firewalld_masquerade.png)

*firewalld masquerade 를 걸자 세 네임스페이스 모두 외부와 통신된다*
