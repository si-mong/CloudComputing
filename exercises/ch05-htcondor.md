# 5장 — HTCondor 클러스터 구축

## 연습문제 2 — CPU 수와 슬롯 수의 관계

### 수행

`work1`, `work2` 의 CPU 를 각각 2개로 변경하고 HTCondor 를 재시작한 뒤 `condor_status` 로 확인했다.

- `slot1@work1.cloud.org`, `slot1@work2.cloud.org` 두 슬롯이 `Unclaimed/Idle`
- `condor_status -af Name Cpus` 로 보니 각 슬롯이 **CPU 2개**를 가지고 있었다

### 왜 슬롯이 2개가 아니라 1개로 보이나

HTCondor 에서 슬롯은 작업 하나를 처리하는 단위이고, 기본적으로 CPU 코어 하나가 슬롯 하나에 해당한다.

| 방식 | 동작 |
| --- | --- |
| **정적 슬롯** (교재) | CPU 수만큼 슬롯이 생성된다. CPU 2개면 `slot1`, `slot2` |
| **분할 가능 슬롯** (이 실습) | 노드당 하나의 슬롯이 CPU 전체를 갖고 있다가, 작업이 제출되면 `request_cpus` 만큼 떼어 **동적 슬롯**을 만든다 |

실습 환경은 `get.htcondor.org` 설치 스크립트의 기본값인 **분할 가능 슬롯(partitionable slot)** 을 쓴다. 그래서 표시되는 슬롯은 노드당 하나지만, 1코어 작업을 노드당 최대 2개까지 동시 실행할 수 있다.

**결론은 같다.** 두 방식 모두 노드의 CPU 수가 동시 실행 가능한 작업 수, 즉 실질적인 슬롯 수를 결정한다. 워커 2대 × CPU 2개이므로 클러스터 전체에서 최대 **4개**를 동시 처리한다.

### 추가 실습 — 동적 슬롯 생성 확인

분할 가능 슬롯이 실제로 CPU 를 나누는지 보려고 `request_cpus = 1` 인 sleep 작업 5개를 제출했다.
([`01-htcondor-cluster/src/jobs/slot_test/sleep.jds`](../01-htcondor-cluster/src/jobs/slot_test/sleep.jds))

| 관찰 | 결과 |
| --- | --- |
| 동적 슬롯 | `work1`, `work2` 에 각각 `slot1_1`, `slot1_2` 생성 (CPU 1개, 메모리 128MB) |
| 동시 실행 | 4개 |
| 5번째 작업 | 남은 CPU 가 없어 **IDLE 로 대기** |
| 원래 슬롯 `slot1` | CPU 2 → 0, 메모리 3579MB → 3323MB |

작업이 요청한 만큼 자원을 떼어 동적 슬롯을 만들고, 동시 실행 가능한 작업 수가 노드의 CPU 수로 제한된다는 것을 확인했다.

## 연습문제 5 — Master 도 작업을 처리하게 만들기 (슬롯 3개)

`main` 은 central manager 와 submit 역할만 가지고 있어 작업을 실행하는 `condor_startd` 가 동작하지 않았다.

`/etc/condor/config.d/01-central-manager.config` 에 다음을 추가하고 재시작했다.

```
use role:get_htcondor_execute
```

> 교재 방식에서는 `DAEMON_LIST` 에 `STARTD` 를 추가하는 것과 같다.

재시작 후 `main` 에서 `condor_startd` 가 실행되는 것을 확인했고, `condor_status` 에 `main`·`work1`·`work2` 의 슬롯 **3개**가 표시되어 main 도 작업을 처리할 수 있게 되었다.

## 연습문제 6 — GPG 의 동작 방식

GPG(GNU Privacy Guard)는 OpenPGP 표준을 구현한 오픈소스 암호화 도구로, 공개 키 암호 방식으로 암호화와 전자 서명을 제공한다.

### 암호화는 하이브리드다

공개 키 암호는 느리다. 그래서

1. 실제 데이터는 임의 생성한 **세션 키로 빠르게 대칭 암호화**한다
2. **세션 키만** 수신자의 공개 키로 암호화해 함께 보낸다
3. 수신자는 자신의 개인 키로 세션 키를 풀고, 세션 키로 데이터를 푼다

### 패키지 검증에 쓰이는 것은 전자 서명이다

1. 배포자가 패키지의 해시 값을 계산하고 **자신의 개인 키로 서명**해 패키지에 포함한다
2. 사용자는 배포자의 공개 키를 미리 받아 **키링**에 등록해 둔다
3. 설치할 때 해시 값을 다시 계산하고, 서명을 공개 키로 검증해 두 해시가 일치하는지 확인한다

일치하면 그 배포자로부터 왔으며(**인증**) 전송 중 변조되지 않았음(**무결성**)을 보장할 수 있다.

교재 5.1.1절의 이 명령이 바로 이 과정이다.

```bash
rpm --import RPM-GPG-KEY-HTCondor
```

등록된 키는 `rpm -qa gpg-pubkey*` 로 확인할 수 있고, 이후 HTCondor 패키지를 설치할 때 RPM 이 이 키로 서명을 검증한다.
