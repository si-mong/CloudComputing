# 04. KVM 가상화와 라이브 마이그레이션

> 교재 10~12장 · 공통 환경은 [docs/environment.md](../docs/environment.md)

UTM 게스트 안에서 다시 KVM 을 돌린다. 서버 두 대(`servera`, `serverb`)를 만들고, 동작 중인 가상머신을 멈추지 않고 옮긴다.

## 절차

### KVM 설치와 가상머신 생성

1. 가상화 패키지 설치, `libvirtd` 시작
2. `virt-install` 로 Rocky 게스트 설치
3. `virsh` 명령 확인
4. 가상머신 복제

### 라이브 마이그레이션

1. `Rocky-KVM-A` / `Rocky-KVM-B` 생성
2. B 의 호스트명 변경 및 **machine-id 재생성**
3. `/etc/hosts`, 방화벽 포트 개방, SSH 키 교환
4. `serverb` 에 공유 이미지 저장소 생성
5. `servera` 에서 CirrOS 게스트 생성, `test.sh` 실행
6. 실행 중인 상태로 마이그레이션
7. `serverb` 에서 작업이 **끊기지 않고 이어지는 것** 확인

복제한 VM 의 `machine-id` 를 다시 만들어야 한다는 점이 중요하다. 같은 ID 를 가지면 DHCP 가 같은 주소를 내준다.

## 가상메모리 레이아웃 분석

`hellocloud.c` 를 작성해 `pmap` 으로 각 변수와 함수가 어느 영역에 있는지 확인했다.

| 대상 | 주소 | 영역 |
| --- | --- | --- |
| `main()` | `0x40078c` | 코드(text) |
| `printf()` | `0x400670` | 코드 내 PLT |
| `init_global` | `0x420044` | 데이터(data) |
| `uninit_global` | `0x42004c` | BSS |
| heap (1MB malloc) | `0xffff9d82f010` | mmap 익명 영역 |
| `local` | `0xffffcbd06ca4` | 스택 |

1MB 를 `malloc` 하면 힙이 아니라 **mmap 익명 영역**에 잡힌다. glibc 가 임계값 이상은 `mmap` 으로 처리하기 때문이다.

## 트러블슈팅

### KVM 복제 실패

**저장소 용량 사전 검사**에 걸렸다. 실제 사용량이 아니라 선언된 디스크 크기 기준으로 검사한다.

### CirrOS 부팅 시 콘솔 출력이 없음

부팅은 되는데 화면에 아무것도 나오지 않았다. 콘솔 장치 설정 문제.

## 파일

| 파일 | 내용 |
| --- | --- |
| [`src/hellocloud.c`](src/hellocloud.c) | 각 영역의 주소를 출력하고 `sleep(600)` 으로 `pmap` 관찰 시간을 번다 |
| [`src/test.sh`](src/test.sh) | 1초마다 카운트와 시각을 출력. 마이그레이션 중 연속성 확인용 |
| [`src/virt-install.md`](src/virt-install.md) | 강의자료와 다르게 지정한 옵션 네 가지 |

```bash
gcc hellocloud.c -o hellocloud && ./hellocloud &
pmap -x $!
```

## 실행 결과

![`virsh migrate --live` 가 100% 로 끝나고 servera 의 도메인 목록이 비워진다](images/01_live_migration.png)

*`virsh migrate --live` 가 100% 로 끝나고 servera 의 도메인 목록이 비워진다*

![serverb 로 넘어간 cirros 에서 카운터가 끊기지 않고 이어진다](images/02_serverb_result.png)

*serverb 로 넘어간 cirros 에서 카운터가 끊기지 않고 이어진다*

![`pmap -x` 로 본 text·data·bss·heap·stack 배치](images/03_hellocloud_pmap.png)

*`pmap -x` 로 본 text·data·bss·heap·stack 배치*
