from flask import Flask
import os
import socket

app = Flask(__name__)

@app.route("/")
def hello():
    name = os.getenv("NAME", "World")
    hostname = socket.gethostname()
    html = (
        "<html>"
        "<body>"
        "<h3>Hello, {name}!</h3>"
        "<p>Hostname: <b>{hostname}</b></p>"
        "<p>This page is served from a container.</p>"
        "</body>"
        "</html>"
    )
    return html.format(name=name, hostname=hostname)

@app.route("/health")
def health():
    return "OK\n"

if __name__ == "__main__":
    app.run(host="0.0.0.0", port=80)
