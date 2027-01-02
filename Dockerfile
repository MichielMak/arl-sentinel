# Built on Docker Hardened Images (dhi.io). Pulling them needs a Docker Hub login.
# The dev image has a shell, apt and pip; the runtime image has none of them and runs as nonroot.

FROM dhi.io/python:3.15-debian13-dev@sha256:255ca2822ef35c0d06719b5ea18e6c9d18801eb540a6630886c58eccd5ebb42f AS build
# Playwright's bundled Node needs libatomic.so.1, which the runtime image lacks.
# Images are built for linux/amd64 only, so the library path is fixed.
RUN apt-get update \
  && apt-get install -y --no-install-recommends libatomic1 \
  && rm -rf /var/lib/apt/lists/* \
  && mkdir -p /out/lib \
  && cp -L /usr/lib/x86_64-linux-gnu/libatomic.so.1 /out/lib/
COPY requirements.txt /tmp/requirements.txt
RUN pip install --no-cache-dir --target /out/deps -r /tmp/requirements.txt

FROM dhi.io/python:3.15-debian13@sha256:d23ee70fff7976bba55b2b163fedac51b47c3d9bf2ec07f458283de2e7802106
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
