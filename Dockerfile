FROM python:3.12-slim
WORKDIR /dbt

RUN apt-get update && apt-get install -y wget curl unzip git && rm -rf /var/lib/apt/lists/*

# DuckDB CLI（Python の duckdb パッケージとバージョンを揃える）
ARG DUCKDB_VERSION=2.0.1
RUN wget -q https://github.com/duckdb/duckdb/releases/download/v${DUCKDB_VERSION}/duckdb-cli-linux-amd64.tar.gz \
    && tar -xzf duckdb-cli-linux-amd64.tar.gz -C /usr/local/bin \
    && rm duckdb-cli-linux-amd64.tar.gz

# Lean 4（elan 経由。バージョンは lean/lean-toolchain で固定）
ENV ELAN_HOME=/opt/elan
ENV PATH=/opt/elan/bin:$PATH
RUN wget -qO- https://raw.githubusercontent.com/leanprover/elan/master/elan-init.sh \
    | sh -s -- -y --no-modify-path --default-toolchain none
COPY lean/lean-toolchain /tmp/lean-toolchain
RUN elan toolchain install "$(cat /tmp/lean-toolchain)" \
    && elan default "$(cat /tmp/lean-toolchain)"

COPY requirements.txt .
RUN pip install -r requirements.txt

COPY packages.yml .
COPY dbt_project.yml .
RUN dbt deps
