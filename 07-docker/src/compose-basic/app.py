from flask import Flask
import os
import socket
import redis
from redis.exceptions import RedisError

app = Flask(__name__)

redis_host = os.getenv("REDIS_HOST", "redis")
redis_client = redis.Redis(
    host=redis_host,
    port=6379,
    decode_responses=True
)

@app.route("/")
def hello():
    name = os.getenv("NAME", "World")
    hostname = socket.gethostname()

    try:
        visits = redis_client.incr("counter")
    except RedisError:
        visits = "<i>cannot connect to Redis</i>"

    html = (
        "<html>"
        "<body>"
        "<h3>Hello, {name}!</h3>"
        "<p>Hostname: <b>{hostname}</b></p>"
        "<p>Visits: <b>{visits}</b></p>"
        "</body>"
        "</html>"
    )

    return html.format(name=name, hostname=hostname, visits=visits)

@app.route("/health")
def health():
    # 과제 캡처가 이 아래에서 잘려 끝부분은 복원한 것이다.
    try:
        redis_client.ping()
    except RedisError:
        return "NG\n", 500
    return "OK\n"

if __name__ == "__main__":
    app.run(host="0.0.0.0", port=80)
