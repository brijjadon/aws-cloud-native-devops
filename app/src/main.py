import os
from flask import Flask, jsonify

app = Flask(__name__)
APP_NAME = os.getenv("APP_NAME", "cloud-native-demo")
APP_ENV = os.getenv("APP_ENV", "dev")

@app.get("/")
def home():
    return jsonify(
        message="Hello from the AWS Cloud-Native DevOps project!",
        app=APP_NAME,
        environment=APP_ENV,
        platform="Docker + Kubernetes + AWS EKS",
    )

@app.get("/health")
def health():
    return jsonify(status="healthy"), 200

@app.get("/ready")
def ready():
    return jsonify(status="ready"), 200

if __name__ == "__main__":
    app.run(host="0.0.0.0", port=int(os.getenv("PORT", "8080")))
