# Built on Docker Hardened Images (dhi.io). Pulling them needs a Docker Hub login.
# The dev image has a shell, apt and pip; the runtime image has none of them and runs as nonroot.

FROM dhi.io/python:3.15-debian13-dev@sha256:e18493bc981a8e6568ed645fe6613f4edb6ac695b2e51e6b37631721d6ea95d8 AS build
# Playwright's bundled Node needs libatomic.so.1, which the runtime image lacks.
# Images are built for linux/amd64 only, so the library path is fixed.
RUN apt-get update \
  && apt-get install -y --no-install-recommends libatomic1 \
  && rm -rf /var/lib/apt/lists/* \
  && mkdir -p /out/lib \
  && cp -L /usr/lib/x86_64-linux-gnu/libatomic.so.1 /out/lib/
COPY requirements.txt /tmp/requirements.txt
RUN pip install --no-cache-dir --target /out/deps -r /tmp/requirements.txt

FROM dhi.io/python:3.15-debian13@sha256:e773cd54c69b04352536ab3f680b664a6976d396eb72f3950982124a4421399a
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
