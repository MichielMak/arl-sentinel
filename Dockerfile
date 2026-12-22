# Built on Docker Hardened Images (dhi.io). Pulling them needs a Docker Hub login.
# The dev image has a shell, apt and pip; the runtime image has none of them and runs as nonroot.

FROM dhi.io/python:3.15-debian13-dev@sha256:032b741494bcef84f6544f49d9fdbed49c98d7240cd2cd24c92b9b75891a7a9e AS build
# Playwright's bundled Node needs libatomic.so.1, which the runtime image lacks.
# Images are built for linux/amd64 only, so the library path is fixed.
RUN apt-get update \
  && apt-get install -y --no-install-recommends libatomic1 \
  && rm -rf /var/lib/apt/lists/* \
  && mkdir -p /out/lib \
  && cp -L /usr/lib/x86_64-linux-gnu/libatomic.so.1 /out/lib/
COPY requirements.txt /tmp/requirements.txt
RUN pip install --no-cache-dir --target /out/deps -r /tmp/requirements.txt

FROM dhi.io/python:3.15-debian13@sha256:cc989e300600ba9c13b0f218b7caf0df422fff887fbc050071f392abfed90dbb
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
