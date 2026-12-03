FROM jenkins/inbound-agent:jdk21

USER root

RUN apt-get update && \
    apt-get install -y --no-install-recommends \
        python3 \
        python3-pip \
        python3-venv \
        git \
        curl \
    && rm -rf /var/lib/apt/lists/*

RUN python3 -m venv /opt/build-env

COPY requirements.txt /tmp/requirements.txt

RUN /opt/build-env/bin/pip install \
    --no-cache-dir \
    -r /tmp/requirements.txt

ENV PATH="/opt/build-env/bin:${PATH}"

USER jenkins

WORKDIR /home/jenkins/agent
