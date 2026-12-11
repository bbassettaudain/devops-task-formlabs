# Pinned to the multi-arch index digest (3.14.11-slim-trixie), so every build
# uses the same base on amd64 and arm64. The tag is kept for readability only;
# Docker resolves the digest. Bump both together to pick up security patches.
FROM python:3.14-slim@sha256:38252129834048ebaf378a26f982717f92dc6328708291e8638eb3d9c5940e58

# Don't write .pyc files at runtime (the root filesystem is read-only in
# Kubernetes) and send stdout/stderr straight to the container log.
ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1 \
    PIP_ROOT_USER_ACTION=ignore

WORKDIR /app

# Dependencies first, so this layer is cached until requirements.txt changes.
# --require-hashes: refuse any package whose hash isn't in requirements.txt,
# so a tampered or re-uploaded file on PyPI fails the build.
COPY requirements.txt .
RUN pip install --no-cache-dir --require-hashes -r requirements.txt

# Includes test.py, so CI can run the unit test inside the shipped image.
COPY helloapp/ helloapp/

# Numeric UID so Kubernetes can verify runAsNonRoot. Files stay root-owned,
# so the app can't modify its own code.
USER 10001
EXPOSE 8080

# --worker-tmp-dir: worker heartbeat files go to tmpfs, not the read-only /tmp.
# --no-control-socket: gunicorn 27 would otherwise create $HOME/.gunicorn/.
# --access-logfile -: log requests to stdout (off by default).
CMD ["gunicorn", "--bind", "0.0.0.0:8080", "-w", "2", \
     "--worker-tmp-dir", "/dev/shm", "--no-control-socket", \
     "--access-logfile", "-", "helloapp.app:app"]
