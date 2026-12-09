# 02. Vagrant + Ansible 자동화

> 교재 7장 · 공통 환경은 [docs/environment.md](../docs/environment.md)

01 에서 손으로 만든 클러스터를 코드로 다시 만든다. Vagrant 가 VM 을 띄우고, Ansible 이 HTCondor 를 구성한다.

## 절차

1. Vagrant 및 플러그인 설치, Ansible 설치
2. `Vagrantfile` 작성 — 노드 3대 정의
3. `vagrant up` 으로 프로비저닝
4. Ansible 인벤토리 구성 및 `ping` 모듈로 통신 확인
5. 플레이북 작성 및 실행
6. `condor_status` 로 클러스터 확인

## 트러블슈팅

### Vagrant 공개 박스를 쓸 수 없음

강의는 `vagrant up` 시 공개 박스 `bento/rockylinux-10` 을 내려받는다. 이 박스에는 **aarch64 이미지가 없다.**

Vagrant 접속에 필요한 설정(vagrant 계정, 기본 키)은 원래 박스에 포함되어 있으므로, **박스를 직접 제작**해 그 설정을 직접 넣어야 했다.

### 워커 노드가 Pool 에 등록되지 않음

플레이북 실행은 성공했는데 `main` 에서 `condor_status` 가 아무것도 출력하지 않았다.

```
condor_status -any
```

로 확인하니 main 의 Collector, Scheduler, Negotiator 만 보이고 워커가 없었다.

원인은 **Rocky Linux 의 기본 활성화된 firewalld** 였다. 워커 노드가 main 의 HTCondor 포트로 보내는 정보가 차단되고 있었다. 강의 환경(Ubuntu)에서는 드러나지 않는 문제다.

포트를 열어준 뒤 정상 등록됐다.

## 파일

| 파일 | 내용 |
| --- | --- |
| [`src/Vagrantfile`](src/Vagrantfile) | 노드 3대 정의. `local/rocky10` 은 **직접 제작한 박스**다 |
| [`src/htcondor.yaml`](src/htcondor.yaml) | 플레이북. cluster / main / worker 3개 플레이 |
| [`src/hosts.ini`](src/hosts.ini) | 인벤토리. 경로는 환경에 맞게 바꾼다 |
| [`src/ansible.cfg`](src/ansible.cfg) | `host_key_checking = False` |

실행:

```bash
vagrant up
ansible-playbook -i hosts.ini htcondor.yaml
```

### 플레이북 구조

| 플레이 | 대상 | 하는 일 |
| --- | --- | --- |
| HTCondor Installation | `cluster` | SELinux permissive, `/etc/hosts`, EPEL, HTCondor 저장소(EL10), condor 설치 |
| Main Node Setup | `main` | `DAEMON_LIST = MASTER, SCHEDD, COLLECTOR, NEGOTIATOR` |
| Worker Node Setup | `worker` | `DAEMON_LIST = MASTER, STARTD` |

`NETWORK_INTERFACE = enp0s1` 로 지정한 부분이 UTM 환경에 맞춘 것이다. 강의 환경에서는 인터페이스 이름이 다르다.

## 실행 결과

![`vagrant up` 한 번으로 올라온 UTM 가상머신 3대](images/01_vagrant_up_utm.png)

*`vagrant up` 한 번으로 올라온 UTM 가상머신 3대*

![main 의 데몬은 정상인데 워커가 등록되지 않는다. firewalld 가 떠 있다](images/02_workers_missing_firewalld.png)

*main 의 데몬은 정상인데 워커가 등록되지 않는다. firewalld 가 떠 있다*

![방화벽을 내리고 워커의 condor 를 재시작하면 2대가 등록된다](images/03_cluster_after_fix.png)

*방화벽을 내리고 워커의 condor 를 재시작하면 2대가 등록된다*
