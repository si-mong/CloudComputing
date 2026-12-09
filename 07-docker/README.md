# 07. Docker — 이미지, 리소스 제한, Compose

교재 Docker 실습(설치 → 이미지·컨테이너 다루기 → 리소스 제한 → Dockerfile → 도커 허브 → Compose)을
Apple Silicon 맥북의 UTM 가상머신에서 수행한 기록이다.

[06. 리눅스 네임스페이스](../06-containers/)에서 `unshare` 로 직접 만들어 본 격리를
Docker 가 어떻게 포장해 쓰는지 이어서 보는 실습이다.

## 구성

| 항목 | 값 |
| --- | --- |
| 호스트 | macOS (Apple Silicon) |
| 게스트 | Rocky Linux 10 (aarch64), UTM |
| 자원 | CPU 4코어, 메모리 4GB |
| 도커 | Docker Engine, 공식 저장소에서 설치 |

가져오는 이미지는 모두 `linux/arm64` 로 받게 된다. 강의자료는 x86_64 기준이라
이미지 ID 와 레이어 해시가 자료와 다르게 나오는데, 이건 정상이다.

## 실습 내용

**1) 이미지와 컨테이너**
`docker pull` 로 Rocky Linux 이미지를 받고, 컨테이너를 ID 와 이름으로 각각 다뤄 봤다.
`docker export` 로 컨테이너를 tar 로 뽑아 `docker import` 로 다시 이미지를 만드는 것까지 확인했다.

**2) 리소스 제한**
cgroup 이 실제로 어떻게 걸리는지 보는 부분이다.

| 옵션 | 확인한 것 |
| --- | --- |
| `--memory` | 제한을 넘기면 컨테이너가 죽는다 |
| `--cpus 1` | 4코어 중 1코어만큼만 쓴다 |
| `--cpuset-cpus 0,2` | 지정한 코어에만 붙는다(pinning). htop 에서 0, 2번만 올라간다 |
| `--cpu-shares` | 경합할 때의 **비율**이다. 1:2 로 주면 대략 37% : 63% 로 갈린다 |

`--cpus` 와 `--cpu-shares` 의 차이가 헷갈렸는데, 전자는 상한이고 후자는 경합 시의 몫이다.
놀고 있는 CPU 가 있으면 `--cpu-shares` 는 제한으로 동작하지 않는다.

**3) Dockerfile**
`src/flask-basic/` — Flask 앱 하나를 `python:3.13-slim` 위에 올린다.
호스트명을 출력하게 해서, 컨테이너를 다시 만들 때마다 값이 바뀌는 걸로 격리를 확인했다.

**4) 도커 허브**
빌드한 이미지에 태그를 붙여 push 하고, 로컬에서 지운 뒤 다시 pull 해서 실행했다.

**5) Docker Compose**
`src/compose-basic/` — web(Flask) + redis 두 서비스를 한 번에 띄운다.
접속할 때마다 Redis 의 카운터가 올라가고, `volumes` 로 붙인 `redis-data` 덕분에
`compose down` 후 다시 올려도 방문 횟수가 유지된다.

## 트러블슈팅

### 태그를 잘못 지정해 push 가 거부됨

도커 허브는 `<사용자명>/<이미지명>:<태그>` 형식을 요구한다.
사용자명 없이 태그를 붙이면 공식 이미지 네임스페이스로 해석되어 권한이 없다며 거부된다.

```
docker tag flask-basic:1.0 <도커허브계정>/flask-basic:1.0
docker push <도커허브계정>/flask-basic:1.0
```

### `.env` 는 커밋하지 않는다

실습에서는 `WEB_PORT`, `REDIS_HOST` 를 `.env` 에 두고 `compose.yaml` 에서 `${WEB_PORT:-8000}` 으로 받았다.
이 저장소에는 `.env.example` 만 두었다.

## 파일

```
src/flask-basic/        Dockerfile 실습 (Flask 단일 컨테이너)
  app.py                호스트명을 출력하는 Flask 앱
  requirements.txt
  Dockerfile
src/compose-basic/      Compose 실습 (web + redis)
  app.py                Redis 카운터로 방문 횟수를 세는 Flask 앱
  requirements.txt
  Dockerfile
  compose.yaml
  .env.example          실습의 .env 내용
```

`compose-basic/app.py` 의 `health()` 는 과제 캡처가 잘려 끝부분을 복원한 것이다.
나머지 파일은 캡처 그대로다.

## 실행 결과

![cpu-share1 과 cpu-share2 를 1:2 로 주면 CPU 가 37% : 63% 로 갈린다](images/01_cpu_shares_stats.png)

*`--cpu-shares` 를 1:2 로 준 두 컨테이너의 `docker stats`*

![빌드한 이미지를 도커 허브로 push](images/02_dockerhub_push.png)

*레이어별로 push 되고 digest 가 찍힌다*

![Compose 로 띄운 web + redis, 방문 횟수 4](images/03_compose_redis_visits.png)

*`compose down` 후 다시 올려도 Redis 볼륨 덕분에 카운터가 이어진다*
