# Cloud Computing Labs on Apple Silicon (aarch64)

학부 클라우드컴퓨팅 교과목의 실습 전 과정을 **Apple Silicon MacBook(M4) + UTM + Rocky Linux 10.1 (aarch64)** 환경에서 다시 수행한 기록이다.

강의는 **Ubuntu 호스트 + VirtualBox + x86_64** 를 전제로 한다. 아키텍처와 가상화 도구가 모두 다르기 때문에, 절차를 그대로 따라가면 상당수가 중간에 막힌다. 이 저장소는 그 차이를 어디서 어떻게 메웠는지를 남긴 것이다.

과제 제출물 보관소가 아니라 **포팅 기록**이다.

| | 강의 환경 | 이 저장소 |
| --- | --- | --- |
| 호스트 OS | Ubuntu | macOS (Apple Silicon M4) |
| 가상화 | VirtualBox | UTM / QEMU |
| 아키텍처 | x86_64 | **aarch64** |
| 게스트 OS | Rocky Linux | Rocky Linux 10.1 (aarch64) |

공통 환경 구성은 [docs/environment.md](docs/environment.md), 강의 환경과 다르게 한 부분만 모은 목록은 [docs/vs-lecture.md](docs/vs-lecture.md) 에 있다.

---

## 실습 목록

| | 주제 | 교재 | 핵심 산출물 |
| --- | --- | --- | --- |
| [01](01-htcondor-cluster/) | HTCondor 클러스터 구성과 작업 처리 | 4~6장 | 잡 디스크립션 파일, 노드 3대 구성 |
| [02](02-automation/) | Vagrant + Ansible 자동화 | 7장 | Vagrantfile, 플레이북 |
| [03](03-aws-dynamic/) | AWS 동적 자원 관리 | 8~9장 | 인스턴스 제어 툴 |
| [04](04-kvm-migration/) | KVM 가상화와 라이브 마이그레이션 | 10~12장 | 마이그레이션 절차, 가상메모리 분석 |
| [05](05-openstack-kolla/) | kolla-ansible 로 오픈스택 구축 | 13장 | globals.yml |
| [06](06-containers/) | 리눅스 네임스페이스 | 14~15장 | 네임스페이스 실습 스크립트 |
| [07](07-docker/) | Docker — 리소스 제한, 도커 허브, Compose | 15장 | Dockerfile, compose.yaml |

---

## 트러블슈팅 색인

이 저장소에서 제일 쓸모 있는 부분이다. 대부분 aarch64 또는 Rocky Linux 10 때문에 생긴 문제다.

| 증상 | 원인 | 위치 |
| --- | --- | --- |
| 게스트가 `cortex-a15` 로 떠 부팅 실패 | QEMU 기본 CPU 모델. `--cpu cortex-a57` 로 지정 | [04](04-kvm-migration/) |
| `utmctl clone` 이 동작하지 않음 | VirtualBox `VBoxManage clonevm` 의 UTM 대응 명령이 불완전 | [01](01-htcondor-cluster/) |
| 작업이 idle 에서 안 넘어감 | 교재의 `Arch == "INTEL"` 조건을 만족하는 슬롯이 없음 | [01](01-htcondor-cluster/) |
| `condor_status` 에 워커 노드가 안 뜸 | Rocky 기본 firewalld 가 HTCondor 포트를 차단 | [02](02-automation/) |
| Vagrant 공개 박스를 쓸 수 없음 | `bento/rockylinux-10` 에 aarch64 이미지가 없어 박스를 직접 제작 | [02](02-automation/) |
| 패키지 설치가 전부 실패 | 보안 그룹 아웃바운드 규칙 누락 | [03](03-aws-dynamic/) |
| 인스턴스 생성이 거부됨 | 조직 SCP 정책 차단 | [03](03-aws-dynamic/) |
| KVM 복제 실패 | 저장소 용량 사전 검사 | [04](04-kvm-migration/) |
| CirrOS 부팅 시 콘솔 출력 없음 | 콘솔 장치 설정 | [04](04-kvm-migration/) |
| 배포 중 SSH 연결이 끊김 | 외부망 인터페이스의 IP 를 Neutron 이 가져감 | [05](05-openstack-kolla/) |
| 다운로드가 0 B/s 로 멈춤 | IPv6 경로 문제 | [05](05-openstack-kolla/) |
| 오픈스택 이미지를 못 받음 | x86_64 태그만 존재 → `openstack_tag_suffix: "-aarch64"` | [05](05-openstack-kolla/) |
| 인스턴스가 ACTIVE 인데 부팅 안 됨 | QEMU 기본 CPU 가 `cortex-a15`(32비트 ARMv7) | [05](05-openstack-kolla/) |
| `iptables: command not found` | Rocky 10 은 nftables + firewalld 만 제공 | [06](06-containers/) |
| 도커 허브 push 가 거부됨 | 태그에 사용자명이 빠져 공식 네임스페이스로 해석됨 | [07](07-docker/) |

---

## 같이 보면 좋은 글

실습 절차는 이 저장소에, 개념과 배경은 블로그에 나눠 두었다.

- 가상화 개념 정리 — 베어메탈부터 컨테이너까지
- KVM 라이브 마이그레이션
- kolla-ansible 로 오픈스택 구축하기

> 링크는 글 공개 후 채운다.

---

## 주의

- 이 저장소의 명령과 설정은 **aarch64 환경 기준**이다. x86_64 에서는 일부가 불필요하거나 다르게 동작한다.
- 교재와 강의자료의 그림·슬라이드는 포함하지 않았다. 직접 만든 결과 화면과 코드만 올린다.
- 비밀값(`passwords.yml`, SSH 키, 액세스 키)은 `.gitignore` 로 제외했다.

---

## 라이선스

코드와 문서는 [MIT License](LICENSE) 를 따른다. 결과 화면 캡처도 같은 조건으로 쓸 수 있다.
다만 교재·강의자료에서 가져온 그림은 애초에 포함하지 않았으므로, 이 라이선스의 대상이 아니다.

