# 13장 — 오픈스택

## 연습문제 5 — 오픈스택의 서비스와 역할

이번 실습에서 kolla-ansible 로 구축한 오픈스택의 `openstack service list` 결과 기준이다.

| 서비스 | 타입 | 역할 |
| --- | --- | --- |
| keystone | identity | 인증·권한 |
| glance | image | 가상머신 이미지 |
| nova | compute | 인스턴스 생명주기 |
| placement | placement | 자원 재고 추적 |
| neutron | network | 가상 네트워크 |
| heat | orchestration | 템플릿 기반 자원 묶음 |
| heat-cfn | cloudformation | AWS CloudFormation 호환 API |

### 각각 하는 일

**keystone** — 사용자·프로젝트·역할을 관리하고 로그인하면 **토큰을 발급**한다. 다른 모든 서비스가 요청마다 이 토큰을 검증하므로 **오픈스택의 출입문**이다. 서비스들의 엔드포인트 목록(카탈로그)도 keystone 이 갖고 있다.

**glance** — 인스턴스를 만들 때 쓰는 cirros, Ubuntu 같은 디스크 이미지를 등록·조회·삭제한다. 디스크 포맷과 UEFI 부팅 여부 같은 메타데이터도 함께 관리한다.

**nova** — 생성·시작·정지·삭제 요청을 받아 하이퍼바이저(libvirt/QEMU/KVM)를 호출한다.

> 이번 실습에서는 `/dev/kvm` 이 없어 **QEMU 에뮬레이션 모드**로 동작하도록 설정했다. ([05](../05-openstack-kolla/) 참고)

**placement** — 각 컴퓨트 노드의 CPU·메모리·디스크 **재고를 추적**한다. nova 가 인스턴스를 어느 노드에 배치할지 결정할 때 조회한다. 원래 nova 의 일부였다가 분리됐다.

**neutron** — 가상 네트워크·서브넷·라우터·보안 그룹·플로팅 IP 를 관리하며, 내부적으로 Open vSwitch 같은 가상 스위치를 제어한다.

> **15장에서 다룬 네트워크 네임스페이스와 veth, 브리지가 실제로 쓰이는 곳**이다. ([15장](ch15-namespaces.md), [06](../06-containers/) 참고)

**heat** — 템플릿(HOT) 하나로 인스턴스·네트워크·볼륨을 묶어 **스택 단위**로 생성·갱신·삭제한다.

**heat-cfn** — heat 가 제공하는 AWS CloudFormation 호환 API. CloudFormation 템플릿을 그대로 쓸 수 있다.

### 목록에 없는 것들

**Horizon**(대시보드)은 자체 API 없이 다른 서비스의 API 를 호출하는 **클라이언트**라서 `service list` 에 나타나지 않는다.

블록 스토리지 **cinder**, 오브젝트 스토리지 **swift** 등은 이번 all-in-one 기본 구성에서 활성화되지 않았다.

### 정리

keystone 이 **인증**을, glance 가 **이미지**를, nova 와 placement 가 **연산 자원**을, neutron 이 **네트워크**를 맡고, heat 가 이들을 묶어 **자동화**하는 구조다.
