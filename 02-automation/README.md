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

## 회수할 코드

- [ ] `Vagrantfile`
- [ ] Ansible 플레이북
- [ ] 인벤토리 파일
