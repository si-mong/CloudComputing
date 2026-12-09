# 01. HTCondor 클러스터 구성과 작업 처리

> 교재 4~6장 · 공통 환경은 [docs/environment.md](../docs/environment.md)

노드 3대(`main`, `work1`, `work2`)로 HTCondor 클러스터를 만들고 작업을 제출한다.

## 구성

| 노드 | 역할 |
| --- | --- |
| main | Central Manager + Submit |
| work1 | Execute |
| work2 | Execute |

## 절차

1. 기준 VM 에 고정 IP 지정, `GRUB_TIMEOUT=0`
2. VM 복제로 `work1`, `work2` 생성
3. `/etc/hosts` 에 세 노드 등록, 호스트명으로 ping 확인
4. SSH 공개키 인증 구성 — 맥 → 3대, 그리고 노드 상호 간
5. HTCondor 설치 및 `condor_status` 확인
6. 작업 제출 — 아래 7가지

## 작업 제출 실습

| | 내용 |
| --- | --- |
| 1 | `date` 단일 작업 |
| 2 | `count` 작업과 로그 확인 |
| 3 | 여러 작업 동시 실행 |
| 4 | 디렉터리 분리로 동시 실행 |
| 5 | 파일 이름 분리로 동시 실행 |
| 6 | `$(Process)` 를 이용한 디렉터리 분리 |
| 7 | 요구사항(requirements)을 갖는 작업 |

7번은 조건을 만족하는 슬롯이 없어 작업이 **idle 상태로 머무는 것**을 먼저 확인하고, 잡 디스크립션을 수정해 실행되게 했다.

## 트러블슈팅

### `utmctl clone` 이 동작하지 않음

교재는 `VBoxManage clonevm` 으로 VM 을 복제한다. UTM 의 대응 명령인 `utmctl clone` 을 시도했으나 정상 동작하지 않아 **UTM GUI 의 복제 기능**을 사용했다.

복제 후에는 각 VM 에서 `GRUB_TIMEOUT` 이 유지되는지, 호스트명과 IP 가 제대로 분리되는지 확인해야 한다.

## 파일

| 경로 | 내용 |
| --- | --- |
| [`src/jobs/`](src/jobs/) | 잡 디스크립션과 실행 스크립트 |
| [`src/hosts.example`](src/hosts.example) | `/etc/hosts` |
| [`src/ssh_config.example`](src/ssh_config.example) | 맥에서 세 노드로 접속하는 `~/.ssh/config` |

```bash
cd src/jobs/01.date && condor_submit date.jds
```

| 디렉터리 | 핵심 |
| --- | --- |
| `01.date` | 가장 단순한 작업. `queue` |
| `02.argument` | `arguments = 1 10` |
| `03.multiple` | `queue 10` — 출력 파일이 겹친다 |
| `04.multiple` | `initialdir` 로 디렉터리 분리 |
| `05.multiple` | `out.$(Process).txt` 로 파일 이름 분리 |
| `06.multiple` | `initialdir = run_$(Process)` — 둘을 합친 형태 |
| `07.requirement` | `requirements` 로 실행 노드 제한 |
| `slot_test` | `request_cpus` / `request_memory` 와 슬롯 수 |

### aarch64 에서 requirements 가 달라진다

교재와 강의자료는 이렇게 쓴다.

```
requirements = (OpSys == "LINUX" && Arch == "INTEL")
```

이 조건을 만족하는 슬롯이 **이 클러스터에는 없다.** 작업은 제출되지만 idle 상태로 머문다. `src/jobs/07.requirement/req-error.jds` 가 그 상태를 재현한다.

`condor_status -long` 으로 확인하면 `Arch = "aarch64"` 다. 그래서 `requirement.jds` 에서는 이렇게 고쳤다.

```
requirements = (OpSys == "LINUX" && Arch == "aarch64")
```

작업이 왜 안 돌아가는지 보여주는 실습이라, 두 파일을 모두 남겨 두었다.

## 실행 결과

![main 에서 본 워커 2대. `Arch` 가 `aarch64` 로 잡힌다](images/01_condor_status.png)

*main 에서 본 워커 2대. `Arch` 가 `aarch64` 로 잡힌다*

![`Arch == "INTEL"` 조건의 작업은 제출되어도 할당되지 않고 머문다](images/02_job_idle_arch_mismatch.png)

*`Arch == "INTEL"` 조건의 작업은 제출되어도 할당되지 않고 머문다*

![조건을 `aarch64` 로 고치자 작업이 실행된다](images/03_requirements_aarch64.png)

*조건을 `aarch64` 로 고치자 작업이 실행된다*
