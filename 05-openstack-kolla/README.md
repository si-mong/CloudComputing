# 05. kolla-ansible 로 오픈스택 구축

> 교재 13장 · 공통 환경은 [docs/environment.md](../docs/environment.md)

VM 한 대에 오픈스택 올인원 환경을 배포한다. 컨테이너 35개가 올라간다.

이 저장소에서 **aarch64 때문에 가장 많이 막힌 실습**이다.

## globals.yml — 강의와 다르게 한 세 줄

```yaml
kolla_base_distro: "ubuntu"          # rocky → ubuntu
openstack_tag_suffix: "-aarch64"     # 추가
nova_compute_virt_type: "qemu"       # kvm → qemu
```

| | 이유 |
| --- | --- |
| `ubuntu` | rocky 계열에 aarch64 컨테이너 이미지가 없다 |
| `-aarch64` | 이미지 태그에 아키텍처를 명시해야 받아진다 |
| `qemu` | 게스트 안에 `/dev/kvm` 이 없다 |

세 번째가 성능을 좌우한다. macOS 의 Hypervisor.framework 가 **중첩 가상화를 게스트에 노출하지 않기** 때문에, 오픈스택이 만드는 인스턴스는 하드웨어 가속 없이 QEMU TCG 에뮬레이션으로 돈다. 느린 것이 정상이다.

## 절차

1. VM 생성 (Rocky Linux 10.1)
2. 호스트 준비 — 패키지 설치, kolla-ansible 설치
3. `globals.yml` 설정
4. `kolla-ansible deploy` — `failed=0` 확인
5. `python-openstackclient` 설치, `openstack service list` 로 7개 서비스 확인
6. `init-runonce` 로 데모 리소스 생성
7. 인스턴스 생성, Horizon 대시보드 접속

## 네트워크

인터페이스 두 개가 필요하다.

| 인터페이스 | 역할 | IP |
| --- | --- | --- |
| `enp0s1` (Shared) | 관리망 (`network_interface`) | `192.168.64.x` |
| `enp0s2` (Host) | 외부망 (`neutron_external_interface`) | **없음** |

외부망 인터페이스는 **IP 를 가지면 안 된다.** Neutron 이 가져가기 때문이다. 그래서 관리 경로로 쓸 수 없고, 인터페이스가 두 개여야 한다.

## 트러블슈팅

### ① 배포 중 SSH 연결이 끊김

외부망 인터페이스의 IP 를 제거하는 순간 그 경로로 들어와 있던 SSH 가 끊겼다. 위의 "인터페이스가 두 개여야 하는 이유" 가 이것이다.

### ② 다운로드가 0 B/s 로 멈춤

IPv6 경로 문제. IPv4 를 우선하도록 조정해 해결했다.

### ③ aarch64 이미지를 못 받아 인스턴스 생성 실패

`openstack_tag_suffix` 로 해결.

### ④ 인스턴스가 ACTIVE 인데 부팅하지 못함

상태는 ACTIVE 인데 콘솔에 아무것도 나오지 않았다. 실제 QEMU 프로세스를 확인하니:

```
qemu-system-aarch64 ... -cpu cortex-a15
```

`cortex-a15` 는 **32비트 ARMv7** CPU 다. 64비트 게스트가 그 위에서 실행될 수 없다. CPU 모델을 지정하지 않으면 QEMU 가 이 값을 기본으로 잡는다.

## 파일

배포를 4단계로 나눠 스크립트로 만들었다. 순서대로 실행한다.

| 파일 | 내용 |
| --- | --- |
| [`src/os_01_prep.sh`](src/os_01_prep.sh) | 호스트 준비, 패키지 및 kolla-ansible 설치 |
| [`src/os_02_config.sh`](src/os_02_config.sh) | `globals.yml` 등 설정 생성 |
| [`src/os_03_deploy.sh`](src/os_03_deploy.sh) | `bootstrap-servers` → `prechecks` → `deploy` |
| [`src/os_04_post.sh`](src/os_04_post.sh) | 클라이언트 설치, 데모 리소스 생성, 확인 |
| [`src/globals.active.yml`](src/globals.active.yml) | `globals.yml` 에서 주석을 뺀 활성 설정 전부 |

`deploy` 는 30분~1시간 걸린다. 스크립트에 tmux 안에서 돌리라고 적어 두었다.

### 활성 설정은 7줄뿐이다

```yaml
workaround_ansible_issue_8743: true
kolla_base_distro: "ubuntu"
openstack_tag_suffix: "-aarch64"
network_interface: "enp0s1"
neutron_external_interface: "enp0s2"
kolla_internal_vip_address: "192.168.64.250"
nova_compute_virt_type: "qemu"
```

나머지 700여 줄은 kolla-ansible 기본 파일 그대로라 저장소에는 넣지 않았다.

> `passwords.yml`, `admin-openrc.sh`, `clouds.yaml` 은 비밀값이 들어 있어 포함하지 않았다.
> 캡처에 `keystone_admin_password` 가 보이는 이미지도 마스킹 후에 올린다.

## 실행 결과

![`kolla-ansible deploy` 의 PLAY RECAP. `failed=0`](images/01_deploy_play_recap.png)

*`kolla-ansible deploy` 의 PLAY RECAP. `failed=0`*

![`cpu_models = cortex-a57` 로 고친 nova-compute 설정](images/02_cpu_models_cortex_a57.png)

*`cpu_models = cortex-a57` 로 고친 nova-compute 설정*

![Horizon 콘솔에서 부팅을 마친 cirros 인스턴스](images/03_instance_console.png)

*Horizon 콘솔에서 부팅을 마친 cirros 인스턴스*
