# 15장 — 리눅스 네임스페이스

## 연습문제 9 — 그림 15.12 의 네트워크 환경 구성

본 실습(p67)의 최종 상태에 `netns3` 를 추가해 그림 15.12 의 구성을 완성했다.

그림에서 **`veth3` 와 `netns3` 의 `lo` 는 회색(Link DOWN)** 으로 표시되어 있으므로, `brif3` 만 `br0` 에 연결하고 `veth3` 는 활성화하지 않은 상태로 두었다.

> 재현 스크립트: [`06-containers/src/ch15_ex9.sh`](../06-containers/src/ch15_ex9.sh), NAT 구성은 [`ch15_ex9_nat.sh`](../06-containers/src/ch15_ex9_nat.sh)

### 목표 구성

```
루트 : br0 = 10.0.100.1,  brif1 / brif2 / brif3 가 br0 에 연결 (모두 UP)
netns1 : lo UP,   veth1 = 10.0.100.101 (UP)
netns2 : lo DOWN, veth2 = 10.0.100.102 (UP)
netns3 : lo DOWN, veth3 = 10.0.100.103 (DOWN)   ← 그림에서 회색
```

`bridge link show` 에서 `brif1`·`brif2` 는 `forwarding` 이지만 **`brif3` 는 `NO-CARRIER` / `state disabled`** 로 나온다. 상대쪽인 `veth3` 가 아직 DOWN 이기 때문이다.

## (a) 네임스페이스 간 통신

| 경로 | 결과 |
| --- | --- |
| netns1 ↔ netns2 | `br0` 를 거쳐 **0% packet loss** |
| netns1 → netns3 (10.0.100.103) | **100% packet loss** |
| netns3 → 바깥 | `Network is unreachable` |

`veth3` 가 DOWN 이라 netns3 의 패킷이 브리지까지 나가지 못한다.

**`veth3` 를 활성화하자 netns1 → netns3 통신이 바로 성공했다.** 그림에서 `veth3` 가 회색이었던 것이 netns3 고립의 원인이었음을 확인할 수 있다.

## (b) 네임스페이스 → 루트

`br0` 에 `10.0.100.1/24` 가 할당되어 있어, `veth3` 활성화 이후에는 **세 네임스페이스 모두** 루트 네임스페이스와 0% packet loss 로 통신된다.

## (c) 루트 → 네임스페이스

`10.0.100.101` / `102` / `103` **세 주소 모두 응답**한다.

`br0` 가 세 veth 의 **공통 L2 구간** 역할을 하고, `br0` 에 할당된 IP 가 루트 쪽 종단이 된다.

## (d) 네임스페이스 → google.com

### 처음에는 모두 실패

각 네임스페이스에 **기본 게이트웨이가 없고** 루트 네임스페이스에 **NAT 설정도 없어** `10.0.100.0/24` 대역이 외부로 나갈 수 없다. 그림 15.12 의 NAT 경로를 구성해야 한다.

### 구성 후 성공

기본 게이트웨이를 `br0`(10.0.100.1)로 지정하고 호스트에 IP 포워딩과 masquerade 를 적용하자, **세 네임스페이스 모두 google.com 과 통신에 성공**했다.

```bash
ip netns exec netnsN ip route add default via 10.0.100.1
sysctl -w net.ipv4.ip_forward=1
firewall-cmd --zone=trusted --change-interface=br0
firewall-cmd --zone=public  --add-masquerade
```

> 교재는 `iptables` 로 MASQUERADE 를 건다. **Rocky Linux 10 에는 `iptables` 바이너리가 없어** firewalld 로 같은 구성을 했다. 자세한 경위는 [06](../06-containers/) 참고.
