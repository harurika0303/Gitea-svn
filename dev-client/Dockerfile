FROM debian:bookworm-slim

RUN apt-get update && apt-get install -y --no-install-recommends \
    git \
    git-svn \
    subversion \
    curl \
    && rm -rf /var/lib/apt/lists/*

# 開発者用作業ディレクトリ
WORKDIR /home/developer

# コンテナを起動したまま待機
CMD ["sleep", "infinity"]
