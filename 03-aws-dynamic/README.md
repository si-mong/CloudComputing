# 03. AWS 동적 자원 관리

> 교재 8~9장

AWS 에 HTCondor Pool 을 올리고, 인스턴스를 프로그램으로 제어해 Pool 크기를 바꾼다.

aarch64 영향이 거의 없는 유일한 실습이다. 대신 계정 정책 쪽에서 막혔다.

## 절차

1. HTCondor 메인 노드 인스턴스 생성
2. 워커 노드 구성 후 **AMI 로 이미지화**
3. 메인 ↔ 워커 SSH 키 교환, HTCondor Pool 키 배치
4. 동적 관리 툴로 인스턴스 제어

## Pool 변화 확인

| 동작 | 슬롯 수 | 비고 |
| --- | --- | --- |
| 메인 노드 start | 1 | 메인만 등록 |
| 워커 노드 start | 2 | 워커가 Pool 에 합류 |
| 워커 AMI 로 create | 3 | 새 인스턴스가 **자동 합류** |
| 생성한 인스턴스 stop | 2 | Pool 에서 제외 |
| 워커 노드 stop | 1 | 메인만 남음 |

AMI 로 만든 인스턴스가 **아무 설정 없이 Pool 에 합류**하는 것이 이 실습의 핵심이다. 이미지에 `CONDOR_HOST` 와 Pool 키가 이미 들어 있기 때문이다.

## 트러블슈팅

### 패키지 설치가 전부 실패

보안 그룹의 **아웃바운드 규칙이 누락**되어 있었다. 인바운드만 신경 쓰다 놓치기 쉽다.

### 인스턴스 생성이 거부됨

조직에 걸린 **SCP(Service Control Policy)** 가 인스턴스 생성을 차단하고 있었다.

## 파일

- [`src/condorStatus.java`](src/condorStatus.java) — 9장 연습문제 3 의 답. 직접 추가한 메서드

교재의 `awsTest.java` 본체는 저장소에 넣지 않았다. 메뉴에 9번 항목과 `case 9` 를 추가하고 이 메서드를 붙이면 된다.

```
Running condor_status on ec2-....compute-1.amazonaws.com ....
Name                OpSys      Arch   State     Activity ...
```

자격 증명은 `AmazonEC2ClientBuilder.defaultClient()` 가 `~/.aws/credentials` 에서 읽는다. 코드에 키를 넣지 않는다. 인스턴스 ID 와 키 파일 경로는 플레이스홀더로 바꿔 두었다.

## 실행 결과

![구성도. 로컬 Java SDK 가 EC2 를 조작하고, 뜬 인스턴스는 스스로 Pool 에 합류한다](images/01_architecture.png)

*구성도. 로컬 Java SDK 가 EC2 를 조작하고, 뜬 인스턴스는 스스로 Pool 에 합류한다*

![AMI 로 생성한 워커까지 합류해 슬롯이 3개가 된다](images/02_condor_status_3slots.png)

*AMI 로 생성한 워커까지 합류해 슬롯이 3개가 된다*

![아웃바운드 규칙이 없어 인스턴스의 외부 요청이 타임아웃된다](images/03_trouble_outbound_timeout.png)

*아웃바운드 규칙이 없어 인스턴스의 외부 요청이 타임아웃된다*
