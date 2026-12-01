# virt-install — 강의자료와 다르게 지정한 옵션

aarch64 게스트를 KVM 없이 띄우기 위해 네 가지를 바꿨다.

| 옵션 | 이유 |
| --- | --- |
| `--virt-type qemu`<br>`--cpu cortex-a57` | `/dev/kvm` 이 없어 `host-passthrough` 를 쓸 수 없다. 소프트웨어 에뮬레이션과, 에뮬레이션 가능한 ARM CPU 모델을 지정했다 |
| `console=ttyAMA0` | ARM 가상머신의 시리얼 콘솔 장치명은 `ttyS0` 가 아니라 `ttyAMA0` 다 |
| `--network network=default` | libvirt 기본 네트워크(`virbr0`)에 연결 |
| `--disk ...,bus=virtio` | 디스크 이미지는 libvirt 기본 저장소에 두고, RAM 2GB · 디스크 10GB 로 줄였다 |

`cortex-a57` 을 고른 것이 중요하다. 지정하지 않으면 QEMU 가 `cortex-a15` 를 기본으로 잡는데, 이는 32비트 ARMv7 이라 64비트 게스트가 부팅하지 못한다. 같은 함정을 [05](../05-openstack-kolla/) 에서 다시 만났다.
