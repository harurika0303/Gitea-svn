# Gitea と GitLab のデータベース設定の違い

## 結論

GitLab でも内部的には PostgreSQL を使っています。
「設定した記憶がない」のは、GitLab が DB を **自分の中に同梱・自動設定** しているからです。

---

## Gitea の場合

Gitea は **単一バイナリ** のシンプルなアプリケーションです。
DB エンジンを自分で選び、`app.ini` に明示的に書く必要があります。

```ini
[database]
DB_TYPE = mysql       ; sqlite3 / mysql / postgres から選ぶ
HOST    = 127.0.0.1:3306
NAME    = gitea
USER    = gitea
PASSWD  = secret
```

| DB        | 備考                                      |
|-----------|-------------------------------------------|
| SQLite3   | デフォルト。ファイル 1 つ、設定不要       |
| MySQL     | 中〜大規模向け。別途 MySQL サーバーが必要 |
| PostgreSQL| 中〜大規模向け。別途 PG サーバーが必要   |

Gitea 自体には DB が付属していないため、**どれを使うか明示的に決める設計** になっています。

---

## GitLab の場合

GitLab は多数のコンポーネントを束ねた **大規模アプリケーション群** です。

### Omnibus インストーラー（公式推奨）

`gitlab-ee` / `gitlab-ce` の `.deb` / `.rpm` パッケージは
**Omnibus パッケージ** と呼ばれ、以下をすべて同梱しています。

| 同梱コンポーネント | 役割                        |
|--------------------|-----------------------------|
| PostgreSQL         | メイン DB（自動起動・設定） |
| Redis              | キャッシュ・ジョブキュー    |
| Nginx              | フロントのリバースプロキシ  |
| Sidekiq            | バックグラウンドジョブ      |
| Puma               | Rails アプリサーバー        |
| Gitaly             | Git リポジトリ操作          |

PostgreSQL は Omnibus が **自動でインストール・初期化・起動** するため、
ユーザーが DB を設定する場面はほぼありません。

### Docker イメージ (`gitlab/gitlab-ce`)

Docker を使った場合も同様で、
コンテナ内に Omnibus が丸ごと入っており、起動時に PostgreSQL が自動で立ち上がります。

```yaml
# docker-compose.yml の例 — DB の設定が見当たらない理由
services:
  gitlab:
    image: gitlab/gitlab-ce:latest
    # ← PostgreSQL はコンテナ内部で自動起動するため、外に見えない
```

---

## 設計思想の違いまとめ

| 項目                 | Gitea                          | GitLab                                  |
|----------------------|--------------------------------|-----------------------------------------|
| アーキテクチャ       | シングルバイナリ               | 多数のサービスを束ねたスイート          |
| DB の同梱            | なし（自分で用意）             | PostgreSQL を Omnibus に同梱            |
| DB の設定            | `app.ini` に明示的に記述       | 自動設定（変更したいときだけ触る）      |
| 外部 DB への切り替え | `app.ini` を書き換えるだけ     | `gitlab.rb` で設定し `gitlab-ctl reconfigure` |
| リソース消費         | 軽量（数十 MB〜）              | 重い（最低 4 GB RAM 推奨）              |
| 向いている規模       | 個人〜中小チーム               | 中〜大規模・エンタープライズ            |

---

## 外部 DB を使いたい場合（GitLab）

GitLab でも外部の PostgreSQL を使う設定は可能です。
`/etc/gitlab/gitlab.rb` で Omnibus 内蔵の PostgreSQL を無効化し、
外部サーバーを指定します。

```ruby
# /etc/gitlab/gitlab.rb
postgresql['enable'] = false   # 内蔵 PostgreSQL を無効化

gitlab_rails['db_adapter']  = 'postgresql'
gitlab_rails['db_host']     = 'db.example.com'
gitlab_rails['db_port']     = 5432
gitlab_rails['db_database'] = 'gitlabhq_production'
gitlab_rails['db_username'] = 'gitlab'
gitlab_rails['db_password'] = 'secret'
```

```bash
sudo gitlab-ctl reconfigure
```

ただし、この設定は主に **HA 構成 (高可用性)** や
**既存の DB クラスターに統合したい** 場合に限って行います。
通常は内蔵 PostgreSQL をそのまま使うのが推奨です。
