# 강의 환경과 다르게 한 것

강의 절차를 그대로 따를 수 없어 바꾼 부분만 모았다. 각 항목의 상세한 경위는 해당 실습 문서에 있다.

## 01 — HTCondor 클러스터

| 강의 | 이 저장소 | 이유 |
| --- | --- | --- |
| `VBoxManage clonevm` 으로 VM 복제 | UTM GUI 의 복제 기능 | `utmctl clone` 이 정상 동작하지 않음 |
| Ubuntu 호스트에서 `ssh-keygen` | 맥 터미널에서 생성 (RSA 3072) | 호스트가 macOS |
| 호스트 전용 어댑터 | UTM Shared (`enp0s1`) | UTM 의 네트워크 모드 구성이 다름 |

## 02 — Vagrant + Ansible

| 강의 | 이 저장소 | 이유 |
| --- | --- | --- |
| 공개 박스 `bento/rockylinux-10` 사용 | **Vagrant 박스를 직접 제작** | 해당 박스에 aarch64 이미지가 없음 |
| 플레이북 실행 후 바로 클러스터 동작 | firewalld 포트 개방 작업 추가 | Rocky 기본 firewalld 가 HTCondor 포트 차단 |

## 03 — AWS

클라우드 쪽이라 아키텍처 영향은 적다. 대신 계정 환경에서 두 가지가 걸렸다.

- 보안 그룹 **아웃바운드 규칙 누락**으로 패키지 설치가 전부 실패
- 조직 **SCP 정책**이 인스턴스 생성을 차단

## 04 — KVM

| 강의 | 이 저장소 | 이유 |
| --- | --- | --- |
| `virt-install` 기본 옵션 | 일부 옵션 변경 | aarch64 게스트 설치 |
| CirrOS 콘솔 바로 출력 | 콘솔 설정 조정 | 부팅 시 출력이 보이지 않음 |

## 05 — 오픈스택 (kolla-ansible)

`globals.yml` 에서 세 줄을 바꿨다. 이 실습에서 가장 중요한 부분이다.

| 항목 | 강의 | 이 저장소 | 이유 |
| --- | --- | --- | --- |
| `kolla_base_distro` | `rocky` | `ubuntu` | rocky 계열에 aarch64 컨테이너 이미지가 없음 |
| `openstack_tag_suffix` | (없음) | `"-aarch64"` | aarch64 이미지 태그 지정 |
| `nova_compute_virt_type` | `kvm` | `qemu` | 게스트 안에 `/dev/kvm` 이 없음 (중첩 가상화 불가) |

세 번째 때문에 인스턴스가 **에뮬레이션**으로 동작한다. 느린 것이 정상이다.

추가로 QEMU 가 aarch64 게스트의 CPU 모델을 지정하지 않으면 기본값 `cortex-a15` 가 잡히는데, 이는 32비트 ARMv7 이라 64비트 게스트가 부팅하지 못한다.

## 06 — 컨테이너

| 강의 | 이 저장소 | 이유 |
| --- | --- | --- |
| `iptables` 로 MASQUERADE 설정 | `firewall-cmd` 로 동일 구성 | Rocky 10 에 `iptables` 바이너리가 없음 |
