FROM node:20-bookworm AS console
WORKDIR /opt/skyline-console
RUN git init && \
    git fetch --depth=1 https://github.com/rackerlabs/skyline-console f889aaef445f61cd39499e4b484d379995ed7bf0 && \
    git checkout --detach FETCH_HEAD
COPY patches/otel-memcached.patch /tmp/otel-memcached.patch
RUN git apply /tmp/otel-memcached.patch && \
    yarn install --frozen-lockfile && \
    yarn build && \
    rm -rf node_modules

FROM ubuntu:22.04
RUN apt update -y && apt install -y --no-install-recommends apt-utils \
    && DEBIAN_FRONTEND=noninteractive apt install -y \
    gcc make nginx traceroute lsof iputils-ping vim git wget curl locales-all ssl-cert \
    python3 python3-pip python3-dev python3-venv python-dev-is-python3

RUN git clone https://github.com/rackerlabs/skyline-apiserver /opt/skyline-apiserver
COPY --from=console /opt/skyline-console /opt/skyline-console
RUN mkdir /opt/skyline-apiserver/skyline_console
RUN tar -czvf /opt/skyline-apiserver/skyline_console/skyline_console.tar.gz -C /opt/skyline-console .
RUN pip install -U /opt/skyline-apiserver/skyline_console/skyline_console.tar.gz
RUN pip install -r /opt/skyline-apiserver/requirements.txt -chttps://releases.openstack.org/constraints/upper/2025.1

RUN pip install /opt/skyline-apiserver -chttps://releases.openstack.org/constraints/upper/2025.1 \
    && apt-get clean \
    && rm -rf ~/.cache/pip \
    && mkdir -p /etc/skyline /var/log/skyline /var/lib/skyline
EXPOSE 443
