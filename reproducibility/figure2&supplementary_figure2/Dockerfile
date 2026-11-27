FROM kwellswrasman/ngsplot@sha256:88a87a754380951aa1aa52bd4c69035ae99424c1cde7dc1c61abbe6ee995e0a0
USER root
RUN apt-get update && apt-get install -y --no-install-recommends \
    openjdk-17-jre-headless=17.0.20.1+1-1~22.04 time=1.9-0.1build2 \
    && rm -rf /var/lib/apt/lists/*
COPY deeptools-linux-64.lock /tmp/deeptools-linux-64.lock
RUN /opt/conda/bin/conda create --yes -p /opt/conda/envs/deeptools-3.5.6 --file /tmp/deeptools-linux-64.lock
ENV JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64
ENV PATH=/usr/lib/jvm/java-17-openjdk-amd64/bin:$PATH
ENV DEEPTOOLS_BIN=/opt/conda/envs/deeptools-3.5.6/bin
