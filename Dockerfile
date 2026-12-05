# Built on Docker Hardened Images (dhi.io). Pulling them needs a Docker Hub login.
# The dev image has a shell, apt and pip; the runtime image has none of them and runs as nonroot.

FROM dhi.io/python:3.15-debian13-dev@sha256:f1e7def2527bba3205749c11b13b401c5ec2e0bd3ef91f71be380c0e64a95ae0 AS build
# Playwright's bundled Node needs libatomic.so.1, which the runtime image lacks.
# Images are built for linux/amd64 only, so the library path is fixed.
RUN apt-get update \
  && apt-get install -y --no-install-recommends libatomic1 \
  && rm -rf /var/lib/apt/lists/* \
  && mkdir -p /out/lib \
  && cp -L /usr/lib/x86_64-linux-gnu/libatomic.so.1 /out/lib/
COPY requirements.txt /tmp/requirements.txt
RUN pip install --no-cache-dir --target /out/deps -r /tmp/requirements.txt

FROM dhi.io/python:3.15-debian13@sha256:e8b42dfa624fca10140536ae2244c711c772f8fd03ee2f860bfb482299a05f1d
COPY --from=build /out/lib/libatomic.so.1 /usr/lib/x86_64-linux-gnu/libatomic.so.1
COPY --from=build /out/deps /opt/deps
COPY app/ /app/
WORKDIR /app
ENV PYTHONPATH=/opt/deps \
  PYTHONUNBUFFERED=1 \
  PYTHONDONTWRITEBYTECODE=1
# One image, two programs: the sentinel by default, `webapp.py` for the web UI.
# DHI's nonroot user; the base image already runs as it, this makes it explicit.
USER 65532:65532
ENTRYPOINT ["python3"]
CMD ["sentinel.py"]
