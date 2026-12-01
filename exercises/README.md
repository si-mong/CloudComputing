# 교재 연습문제

실습과 별개로 정리한 개념 문제 답안이다. 장별로 나눴다.

| 장 | 문서 | 다룬 것 |
| --- | --- | --- |
| 1 | [개론](ch01-intro.md) | 클라우드의 정의, 성능·용량 확장, 가상화 3범주, HTC·HPC·그리드의 관계, 데이터센터 3대 이슈 |
| 2 | [클라우드 서비스](ch02-cloud-services.md) | 멀티테넌시 장단점, 동일 개발환경 사례, 다국적 데이터 분쟁 |
| 3 | [HPC 와 HTC](ch03-hpc-htc.md) | TOP500 속도 비유, 의존성 있는 작업, 인피니밴드와 RDMA |
| 4 | [SSH](ch04-ssh.md) | SSH 연결 7단계, 공개 키 암호, root 접근 제어 |
| 5 | [HTCondor 구축](ch05-htcondor.md) | CPU 수와 슬롯 수, main 노드 작업 처리, GPG |
| 6 | [작업 처리](ch06-jobs.md) | checkpointing 과 remote system call, DAGMan |
| 7 | [자동화](ch07-automation.md) | 자동화 도구 비교, 멱등성 |
| 8 | [AWS 의 AMI](ch08-aws-ami.md) | AMI 4종 분류, 인스턴스 타입 읽는 법 |
| 9 | [동적 자원 관리](ch09-dynamic-resources.md) | `condor_status` 메뉴 추가, 국내 클라우드 API |
| 11 | [가상메모리](ch11-virtual-memory.md) | `pmap` 분석, Memory Ballooning |
| 13 | [오픈스택](ch13-openstack.md) | 서비스 7개의 역할 |
| 14 | [컨테이너](ch14-containers.md) | 컨테이너가 유리한 사례와 이유 |
| 15 | [네임스페이스](ch15-namespaces.md) | 그림 15.12 구성과 통신 확인 |

## 실습과 이어지는 문제들

문제를 풀면서 실제로 만든 것이 있는 경우 해당 실습으로 링크해 두었다.

| 문제 | 실습 |
| --- | --- |
| 5장 2 — 동적 슬롯 생성 확인 | [01](../01-htcondor-cluster/) `src/jobs/slot_test/` |
| 7장 8 — 멱등성 재실행 확인 | [02](../02-automation/) `src/htcondor.yaml` |
| 9장 3 — `condorStatus()` 구현 | [03](../03-aws-dynamic/) `src/condorStatus.java` |
| 11장 5 — `hellocloud.c` 작성 | [04](../04-kvm-migration/) `src/hellocloud.c` |
| 15장 9 — 그림 15.12 구성 | [06](../06-containers/) `src/ch15_ex9.sh` |

> 교재의 그림과 문제 지문은 옮기지 않았다. 직접 쓴 답안만 정리한 것이다.
