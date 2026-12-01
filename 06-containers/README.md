# 06. 리눅스 네임스페이스와 Docker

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

## 회수할 코드

- [x] `src/ch15_demo.sh`
- [x] `src/ch15_ex9_nat.sh`
- [ ] `pid_namespace.c`
