FROM debian:bookworm-slim

# SVN + Trac (Python3 SVN バインディング込み)
RUN apt-get update && apt-get install -y \
    subversion \
    python3 \
    python3-pip \
    python3-subversion \
    netcat-openbsd \
    && rm -rf /var/lib/apt/lists/*

# Trac を pip でインストール (bookworm では apt パッケージなし)
RUN pip3 install --break-system-packages trac

COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

EXPOSE 3690 8080

ENTRYPOINT ["/entrypoint.sh"]
