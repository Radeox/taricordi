FROM ghcr.io/cirruslabs/flutter:3.29.3

RUN apt-get update \
    && apt-get install -y --no-install-recommends libsqlite3-dev sqlite3 \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app
