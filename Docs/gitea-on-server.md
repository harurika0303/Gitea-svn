# Gitea をサーバーに直接インストールする方法

Docker を使わず、Windows Server や Linux サーバーに Gitea を直接セットアップする手順と、
Apache / Nginx をリバースプロキシとして使う方法を説明します。

---

## 1. Gitea バイナリのダウンロード

Gitea は単一バイナリで動作します。公式リリースページからダウンロードできます。

```
https://dl.gitea.com/gitea/
```

| OS                  | ファイル名の例                     |
|---------------------|------------------------------------|
| Linux (amd64)       | `gitea-1.x.x-linux-amd64`         |
| Linux (arm64)       | `gitea-1.x.x-linux-arm64`         |
| Windows (amd64)     | `gitea-1.x.x-windows-4.0-amd64.exe` |

---

## 2. Linux サーバーへのインストール

### 2-1. ユーザー作成・ディレクトリ準備

```bash
# 専用ユーザーを作成 (ログイン不可)
sudo adduser \
  --system --shell /bin/bash --gecos 'Gitea' \
  --group --disabled-password \
  --home /home/git git

# 必要なディレクトリを作成
sudo mkdir -p /var/lib/gitea/{custom,data,log}
sudo chown -R git:git /var/lib/gitea/
sudo chmod -R 750 /var/lib/gitea/

sudo mkdir -p /etc/gitea
sudo chown root:git /etc/gitea
sudo chmod 770 /etc/gitea
```

### 2-2. バイナリの配置

```bash
# バイナリをダウンロードして配置
wget -O gitea https://dl.gitea.com/gitea/1.22.0/gitea-1.22.0-linux-amd64
chmod +x gitea
sudo mv gitea /usr/local/bin/gitea
```

### 2-3. systemd サービスの登録

`/etc/systemd/system/gitea.service` を作成します。

```ini
[Unit]
Description=Gitea (Git with a cup of tea)
After=network.target
After=mysqld.service  # MySQL を使う場合

[Service]
RestartSec=2s
Type=simple
User=git
Group=git
WorkingDirectory=/var/lib/gitea/
ExecStart=/usr/local/bin/gitea web --config /etc/gitea/app.ini
Restart=always
Environment=USER=git HOME=/home/git GITEA_WORK_DIR=/var/lib/gitea

[Install]
WantedBy=multi-user.target
```

```bash
sudo systemctl daemon-reload
sudo systemctl enable --now gitea
```

---

## 3. Windows Server へのインストール

### 3-1. exe の配置

1. `gitea-x.x.x-windows-4.0-amd64.exe` を `C:\gitea\gitea.exe` などに配置
2. データ用ディレクトリ `C:\gitea\data\` を作成

### 3-2. Windows サービス化 (NSSM を使う方法)

NSSM (Non-Sucking Service Manager) を使うと、exe を Windows サービスとして登録できます。

```powershell
# NSSM をダウンロードして PATH に追加後
nssm install gitea "C:\gitea\gitea.exe"
nssm set gitea AppParameters "web --config C:\gitea\app.ini"
nssm set gitea AppDirectory "C:\gitea"
nssm set gitea Start SERVICE_AUTO_START
nssm start gitea
```

### 3-3. WinSW を使う方法 (NSSM の代替)

Microsoft 製の WinSW でもサービス登録できます。`gitea-service.xml` を作成して管理します。

---

## 4. データベースの選択

| DB         | 用途                              |
|------------|-----------------------------------|
| SQLite     | 小規模・検証用（設定不要）        |
| MySQL/MariaDB | 中〜大規模・本番向け           |
| PostgreSQL | 中〜大規模・本番向け              |

本番環境では MySQL / PostgreSQL を推奨します。

---

## 5. リバースプロキシの設定

Gitea はデフォルトで `3000` 番ポートで動作します。
外部には 80 (HTTP) / 443 (HTTPS) で公開するために、
**Apache** または **Nginx** をリバースプロキシとして使用します。

---

### 5-1. Apache の場合

必要なモジュールを有効化します。

```bash
sudo a2enmod proxy proxy_http rewrite headers
sudo systemctl restart apache2
```

`/etc/apache2/sites-available/gitea.conf` を作成します。

```apache
<VirtualHost *:80>
    ServerName git.example.com

    # HTTP → HTTPS リダイレクト (任意)
    Redirect permanent / https://git.example.com/
</VirtualHost>

<VirtualHost *:443>
    ServerName git.example.com

    SSLEngine on
    SSLCertificateFile    /etc/ssl/certs/your-cert.pem
    SSLCertificateKeyFile /etc/ssl/private/your-key.pem

    ProxyPreserveHost On
    ProxyRequests     Off
    ProxyPass         / http://127.0.0.1:3000/
    ProxyPassReverse  / http://127.0.0.1:3000/

    RequestHeader set X-Forwarded-Proto "https"
</VirtualHost>
```

```bash
sudo a2ensite gitea.conf
sudo systemctl reload apache2
```

---

### 5-2. Nginx の場合 (参考)

```nginx
server {
    listen 80;
    server_name git.example.com;
    return 301 https://$host$request_uri;
}

server {
    listen 443 ssl;
    server_name git.example.com;

    ssl_certificate     /etc/ssl/certs/your-cert.pem;
    ssl_certificate_key /etc/ssl/private/your-key.pem;

    location / {
        proxy_pass         http://127.0.0.1:3000;
        proxy_set_header   Host              $host;
        proxy_set_header   X-Real-IP         $remote_addr;
        proxy_set_header   X-Forwarded-For   $proxy_add_x_forwarded_for;
        proxy_set_header   X-Forwarded-Proto https;
    }
}
```

---

## 6. Gitea 側の設定 (`app.ini`)

リバースプロキシ経由で動かす場合、`/etc/gitea/app.ini` に以下を設定します。

```ini
[server]
DOMAIN           = git.example.com
ROOT_URL         = https://git.example.com/
HTTP_ADDR        = 127.0.0.1   ; ループバックのみリッスン (外部直接アクセス禁止)
HTTP_PORT        = 3000
PROTOCOL         = http        ; Gitea 自体は HTTP、TLS はプロキシ側で終端
```

> **ポイント:** `HTTP_ADDR = 127.0.0.1` にしておくと、Gitea の 3000 番ポートに
> 外部から直接アクセスできなくなり、必ずプロキシを経由させられます。

---

## 7. Docker との比較まとめ

| 項目              | Docker 構成               | サーバー直接インストール             |
|-------------------|---------------------------|--------------------------------------|
| セットアップの手軽さ | 高い (compose up のみ)  | やや手間がかかる                     |
| 本番運用           | 可能 (要ボリューム管理)  | 一般的な本番スタイル                 |
| HTTPS 終端         | Traefik / Nginx コンテナ | Apache / Nginx をホストで設定        |
| システムサービス   | Docker デーモンに依存     | systemd / Windows サービスで管理     |
| アップデート       | イメージ差し替え          | バイナリ差し替え + サービス再起動    |
| Windows 対応       | Docker Desktop が必要     | exe をそのまま動かせる               |

---

## 参考リンク

- [Gitea 公式インストールドキュメント](https://docs.gitea.com/installation/install-from-binary)
- [Gitea リリースページ](https://dl.gitea.com/gitea/)
- [Apache リバースプロキシ設定 (Gitea Docs)](https://docs.gitea.com/administration/reverse-proxies#apache-httpd)
- [Nginx リバースプロキシ設定 (Gitea Docs)](https://docs.gitea.com/administration/reverse-proxies#nginx)
- [NSSM (Windows サービス化)](https://nssm.cc/)
