# 9장 — AWS 동적 자원 관리

## 연습문제 3 — `condor_status` 를 프로그램 툴에서 직접 실행

### 왜 필요했나

기존 프로그램으로 인스턴스를 시작·중지한 뒤 Condor Pool 이 어떻게 바뀌었는지 보려면, **메인 노드에 따로 SSH 로 접속해서** `condor_status` 를 실행해야 했다. 이 과정을 없애기 위해 메뉴에 **9번 `condor status`** 를 추가했다.

### 동작 순서

1. AWS SDK 의 `describeInstances` 로 메인 노드의 상태와 **퍼블릭 DNS 를 조회**한다
2. `running` 이 아니면 안내 메시지만 출력하고 끝낸다
3. `ProcessBuilder` 로 `ssh -i <키> rocky@<메인 노드 DNS> condor_status` 를 실행하고, 출력을 그대로 보여준다

**1번이 핵심이다.** 메인 노드는 중지했다 다시 시작할 때마다 퍼블릭 DNS 가 바뀐다. 그래서 주소를 코드에 고정하지 않고 **실행할 때마다 조회**하도록 했다.

### 적용

`awsTest.java` 에 `condorStatus()` 메서드를 추가하고, 메뉴 출력 부분에 9번 항목을, `switch` 문에 `case 9` 를 추가했다. 다시 컴파일하면 메뉴에 `9. condor status` 가 나타난다.

`start instance(3)` 으로 메인 노드를 시작한 뒤 9번을 선택하자, **별도로 SSH 하지 않고도** 프로그램이 주소를 조회해 `condor_status` 를 실행하고 결과를 출력했다. 메인 노드만 실행 중이므로 슬롯은 1개로 표시됐다.

> 메서드 전문은 [`03-aws-dynamic/src/condorStatus.java`](../03-aws-dynamic/src/condorStatus.java) 에 있다.

## 연습문제 12 — VM 제어 API 를 제공하는 국내 클라우드

국내 주요 퍼블릭 클라우드도 AWS 처럼 가상머신을 프로그램으로 생성·제어하는 API 를 제공한다.

### 네이버 클라우드 플랫폼 (NCP)

- RESTful 방식의 **Ncloud API**. 응답은 기본 JSON (XML 도 지원)
- 요청마다 Access Key 와 Timestamp 를 헤더에 넣고, Secret Key 로 만든 **HMAC-SHA256 서명**(`x-ncp-apigw-signature-v2`)을 함께 보낸다
- 서버(VM)를 생성·시작·중지·반납하는 **Server API** 가 있다
- 서비스별 SDK 와 CLI 도 제공

AWS 의 Access Key / Secret Key 구조와 비슷해서, 이번 과제의 프로그램과 **같은 방식으로 구현할 수 있다.**

### NHN Cloud

- **OpenStack 기반** 인프라. Instance(VM), 이미지, 네트워크를 API 로 제어
- 콘솔에서 API 비밀번호와 테넌트 ID 를 확인한 뒤 `POST /v2.0/tokens` 로 토큰을 발급받는다
- 이후 요청마다 `X-Auth-Token` 헤더에 토큰을 넣어 인증

토큰 발급 응답에 서비스별 엔드포인트 목록이 함께 오는 등 **Keystone·Nova 의 방식을 그대로 따른다.** [05](../05-openstack-kolla/) 에서 오픈스택을 다뤄 봤다면 익숙하게 쓸 수 있다.

### KT Cloud

- Open API 와 Python SDK
- `deployVirtualMachine`(생성), `stopVirtualMachine`(중지), `destroyVirtualMachine`(삭제)처럼 **작업 이름으로 호출**하는 방식
- VM 생성처럼 오래 걸리는 작업은 결과를 바로 주지 않고 **작업 ID(job ID)** 를 돌려준다. `queryAsyncJobResult` 로 끝났는지 주기적으로 확인해야 한다

이 **비동기 처리 방식**이 특징이다.

### 정리

| 사업자 | 인증 방식 |
| --- | --- |
| NCP | AWS 처럼 키 기반 서명 |
| NHN Cloud | OpenStack 토큰 |
| KT Cloud | 작업 단위의 비동기 API |

인증 방식은 업체마다 다르지만, 셋 모두 VM 의 **생성·시작·중지·삭제**를 API 로 제공한다. 이번 과제의 `awsTest.java` 같은 동적 자원 관리 도구를 국내 클라우드에서도 만들 수 있다.
