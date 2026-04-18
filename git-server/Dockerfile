FROM gitea/gitea:latest

USER root

# git-svn と subversion をインストール (Gitea は Alpine ベース)
RUN apk add --no-cache git-svn subversion bash curl

COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

# /usr/bin/git (Alpine 版、git-svn 対応) を優先させる
RUN echo 'export PATH=/usr/bin:$PATH' >> /etc/profile

ENTRYPOINT ["/entrypoint.sh"]
