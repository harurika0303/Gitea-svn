# git-svn ハンズオン環境 (Gitea 版)

SVN サーバー (Trac + svnserve)、Git サーバー (Gitea)、開発者クライアントの 3 コンテナ構成で、
`git-svn` を使った移行を自分で操作して確認できる環境です。

## 構成

```
.
├── compose.yaml
├── svn-repo/                    # ローカルのプロジェクトファイル (SVN にインポートされる)
│   ├── ProjectAlpha/            # src/, tests/
│   ├── ProjectBeta/             # src/, config/
│   └── ProjectGamma/            # lib/
├── svn-server/                  # SVN + Trac (Debian + svnserve + tracd)
│   ├── Dockerfile
│   └── entrypoint.sh
├── git-server/                  # Gitea + git-svn
│   ├── Dockerfile
│   └── entrypoint.sh
└── dev-client/                  # 開発者クライアント (git + git-svn)
    └── Dockerfile
```

### コンテナの役割

| コンテナ    | イメージ                 | ポート      | 役割                              |
|-------------|--------------------------|-------------|-----------------------------------|
| svn-server  | Debian Bookworm + Trac   | 3690 / 8080 | SVN リポジトリ公開 + Trac Web UI  |
| git-server  | Gitea + git-svn          | 3000 / 2222 | Gitea Web UI                      |
| dev-client  | Debian Bookworm          | (なし)      | 開発者の作業環境 (git-svn clone・git push) |

### SVN リポジトリ構造 (trunk 直下に複数プロジェクト)

`./svn-repo/` がコンテナ起動時に SVN の `trunk/` にインポートされます。

```
svn://svn-server/repo/
├── trunk/
│   ├── ProjectAlpha/   src/, tests/
│   ├── ProjectBeta/    src/, config/
│   └── ProjectGamma/   lib/
├── branches/
└── tags/
```

## 起動方法

```bash
# バックグラウンドでビルド・起動
docker compose up -d --build
```

Gitea は起動に **30 秒〜1 分**ほどかかります。以下のログで `準備完了` が出るまで待ってください。

```bash
docker logs -f git-server 2>&1 | grep -m1 "準備完了"
```

## Web UI へのアクセス

| サービス              | URL                        | ユーザー | パスワード       |
|-----------------------|----------------------------|----------|------------------|
| Trac (SVN ブラウザ)  | http://localhost:8080/proj | (不要)   | (不要)           |
| Gitea                 | http://localhost:3000      | root     | Kp7-dJ2-qB5-nM9  |

## Trac でのリポジトリ閲覧

`http://localhost:8080/proj` にアクセスし、画面上部のナビゲーションバーから操作します。

### ファイルを閲覧する

上部メニューの "Browse Source" をクリック、または直接アクセスします。

```
http://localhost:8080/proj/browser
```

`trunk/` → `ProjectAlpha/` などのようにディレクトリをたどれます。

### コミット履歴を見る

上部メニューの "Timeline" をクリック、またはログページに直接アクセスします。

```
http://localhost:8080/proj/log/trunk
```

### よく使うページへの直リンク

| ページ                       | URL                                                   |
|------------------------------|-------------------------------------------------------|
| ファイルブラウザ (ルート)    | http://localhost:8080/proj/browser                    |
| trunk 直下                   | http://localhost:8080/proj/browser/trunk              |
| ProjectAlpha                 | http://localhost:8080/proj/browser/trunk/ProjectAlpha |
| コミットログ (trunk)         | http://localhost:8080/proj/log/trunk                  |
| タイムライン                 | http://localhost:8080/proj/timeline                   |

## Gitea 初期設定

### インストールウィザード画面について

本環境では `compose.yaml` の環境変数で設定済みのため、通常はインストールウィザードをスキップして直接ログイン画面が表示されます。  
ただし、ボリュームを初期化した直後など、稀にセットアップ画面 (`http://localhost:3000`) が表示される場合があります。その際は以下を参考に設定してください。

> **注意:** Docker 内で Gitea を実行している場合、ホスト名 (`localhost`) はコンテナ内部を指します。  
> 外部からアクセスする場合は適切なドメインに変更してください。

---

#### データベース設定

Gitea の動作には MySQL / PostgreSQL / MSSQL / SQLite3 / TiDB のいずれかが必要です。  
本環境では軽量な **SQLite3** を使用しています（追加サーバー不要）。

| フィールド               | **入力値**             | 説明                                                  |
|--------------------------|------------------------|-------------------------------------------------------|
| **データベースのタイプ** | **`SQLite3`** を選択   | MySQL 等は別途 DB サーバーが必要。本環境は SQLite3    |
| **パス**                 | `/data/gitea/gitea.db` | SQLite3 のデータファイルの保存先（自動入力されている） |

> MySQL / PostgreSQL を選んだ場合はホスト・ユーザー名・パスワード・DB 名も入力します。

---

#### 基本設定

| フィールド                   | **入力値**                    | 説明                                                                    |
|------------------------------|-------------------------------|-------------------------------------------------------------------------|
| **サイトタイトル**           | `Gitea: Git with a cup of tea` | 変更不要（任意のサイト名）                                             |
| **リポジトリのルートパス**   | `/data/data/gitea-repositories` | 変更不要（自動入力されている）                                        |
| **Git LFS ルートパス**       | `/data/data/lfs`              | 変更不要。空欄にすると LFS が無効になる                                |
| **実行ユーザー名**           | `git`                         | 変更不要。**Linux OS 上のユーザー名**（後述）                          |
| **サーバードメイン**         | **`localhost`**               | ホスト PC からアクセスする場合は `localhost` のまま                    |
| **SSH サーバーのポート**     | **`22`**                      | コンテナ内部のポート。ホストからは `2222` で公開される                  |
| **Gitea HTTP ポート**        | **`3000`**                    | 変更不要                                                                |
| **Gitea のベース URL**       | **`http://localhost:3000/`**  | 変更不要。外部公開する場合はドメインを変更する                         |
| **ログの保存先パス**         | `/data/log`                   | 変更不要（自動入力されている）                                         |

> #### 「実行ユーザー名 `git`」と「管理者ユーザー `root`」の違い
>
> | 項目               | 名前   | 何者か                                                                 |
> |--------------------|--------|------------------------------------------------------------------------|
> | **実行ユーザー名** | `git`  | **Linux (コンテナ内) の OS ユーザー**。Gitea プロセス自体を動かす低権限アカウント。`root` ではない。 |
> | **管理者ユーザー** | `root` | **Gitea アプリケーション内** の管理者アカウント名。Linux の `root` とは無関係。 |
>
> つまり「OS の `git` ユーザーが Gitea を起動し、Gitea の中に `root` というアプリアカウントがある」という二層構造です。  
> どちらも変更可能ですが、混乱を避けたい場合は管理者アカウント名を `admin` などに変更しても問題ありません。

---

#### オプション設定

| セクション                       | 本環境での対応                                                                   |
|----------------------------------|----------------------------------------------------------------------------------|
| **メール設定**                   | 空欄のまま（ハンズオン環境ではメール不要）                                       |
| **サーバーと外部サービスの設定** | 空欄のまま（外部連携不要）                                                       |
| **管理者アカウントの設定**       | 下記の値を入力する（入力しない場合、初回ログイン時に管理者ユーザーが作成される）|

管理者アカウント設定の入力値：

| フィールド           | **入力値**          |
|----------------------|---------------------|
| **管理者ユーザー名** | `root`              |
| **パスワード**       | `Kp7-dJ2-qB5-nM9`  |
| **メールアドレス**   | `admin@gitea.local` |

---

#### 環境変数と設定ファイルの関係

画面下部に表示される環境変数（`GITEA__database__DB_TYPE` など）は、  
`compose.yaml` で設定した値が反映されており、設定は `/data/gitea/conf/app.ini` に書き込まれます。

| 環境変数                        | 対応フィールド            | 本環境の値                        |
|---------------------------------|---------------------------|-----------------------------------|
| `GITEA__database__DB_TYPE`      | データベースのタイプ      | `sqlite3`                         |
| `GITEA__database__PATH`         | データベースのパス        | `/data/gitea/gitea.db`            |
| `GITEA__server__DOMAIN`         | サーバードメイン          | `localhost`                       |
| `GITEA__server__ROOT_URL`       | Gitea のベース URL        | `http://localhost:3000`           |
| `GITEA__server__HTTP_PORT`      | Gitea HTTP ポート         | `3000`                            |
| `GITEA__server__SSH_DOMAIN`     | SSH ドメイン              | `localhost`                       |
| `GITEA__server__SSH_PORT`       | SSH サーバーのポート      | `2222`                            |
| `GITEA__server__SSH_LISTEN_PORT`| SSH 内部リッスンポート    | `22`                              |
| `GITEA__security__INSTALL_LOCK` | インストール済みフラグ    | `true`（ウィザードをスキップ）    |
| `GITEA__security__SECRET_KEY`   | セキュリティキー          | セッション暗号化に使用            |
| `GITEA__log__LEVEL`             | ログレベル                | `Info`                            |

> **本番環境では** `SECRET_KEY` を十分にランダムな文字列に変更してください。

---

### 初回ログイン

1. ブラウザで `http://localhost:3000` を開きます。
2. 右上の **"サインイン"** をクリックします。
3. 以下の認証情報を入力してログインします。

   | 項目       | 値              |
   |------------|-----------------|
   | ユーザー名 | `root`          |
   | パスワード | `Kp7-dJ2-qB5-nM9` |

### ユーザー設定 (プロフィール)

`http://localhost:3000/user/settings` を開きます。

| 項目                    | 説明                                                    |
|-------------------------|---------------------------------------------------------|
| **ユーザー名**          | ログイン ID。URL にも使われる (`/root/...`)             |
| **メールアドレス**      | 通知メールや Gravatar アバターに使用される              |
| **パスワード変更**      | 既存パスワードを入力後、新パスワードを設定できる        |
| **表示名**              | Web UI に表示されるニックネーム                        |

### リポジトリの作成

#### Organization を使った構成

**なぜ Organization を使うのか**

- `root` の個人リポジトリに一般ユーザーを追加すると、設定ミスで `root` 権限に近い操作が可能になるリスクがある
- Organization ではメンバーごとに **Owner / Developer / Reporter** などのロールを設定でき、リポジトリの作成・削除は Owner のみに限定できる
- `root` は管理者として Organization を管理するだけでよく、日常の Push/Pull は一般ユーザーが行う

**手順**

1. **Organization を作成する**（`root` で操作）  
   右上の **`+`** → **"新しい組織"** または `http://localhost:3000/org/create`

   | フィールド   | **入力値**        | 説明                                                              |
   |--------------|-------------------|-------------------------------------------------------------------|
   | **組織名**   | `myorg`           | リポジトリ URL に使われる (`/myorg/...`)                          |
   | **表示**     | **`プライベート`** | 組織メンバーにのみ表示される。本番環境では推奨                   |
   |              | `限定`            | ログイン済みユーザー全員に表示される                             |
   |              | `公開`            | 未ログインを含む全員に表示される                                 |
   | **許可**     | 任意              | チェックを入れると、リポジトリ管理者がチームのアクセス権を追加・削除できるようになる |

2. **一般ユーザーを作成する**（`root` で操作）  
   右上の **root アイコン** → **"サイト管理"** → **"アイデンティティとアクセス"** → **"ユーザーアカウント"** → **"ユーザーアカウントの追加"**  
   または `http://localhost:3000/-/admin/users/new`

   | フィールド                 | **入力値**              | 説明                                                            |
   |----------------------------|-------------------------|-----------------------------------------------------------------|
   | **認証ソース**             | `ローカル`                 | ローカル認証（デフォルト）。LDAP等を使わない限り変更不要        |
   | **ユーザーの公開範囲**     | `プライベート`          | プロフィールをメンバー以外に見せない。本番環境では推奨          |
   |                            | `限定`                  | ログイン済みユーザー全員に表示                                  |
   |                            | `公開`                  | 未ログインを含む全員に表示                                      |
   | **ユーザー名**             | `developer`             |                                                                 |
   | **メールアドレス**         | `developer@gitea.local` |                                                                 |
   | **パスワード**             | `Dev-Pass-2024`         |                                                                 |

3. **一般ユーザーを Organization に追加する**（`root` で操作）  
   `http://localhost:3000/org/myorg/teams` → **"チームを作成"**

   まず `developer` 用のチームを作成します。

   **基本情報**

   | フィールド     | **入力値**    | 説明                       |
   |----------------|---------------|----------------------------|
   | **チーム名**   | `developer`   | 短く覚えやすい名前にする   |
   | **説明**       | 任意          | チームの目的や役割を記述   |

   **リポジトリアクセス**

   | フィールド                 | **入力値**            | 説明                                               |
   |----------------------------|-----------------------|----------------------------------------------------|
   | **リポジトリアクセス**     | `すべてのリポジトリ`  | myorg 配下の全リポジトリにアクセス可能             |
   | **リポジトリを作成**       | **チェックしない**    | 一般メンバーがリポジトリを新規作成できないようにする |

   **権限**

   | フィールド   | **入力値**           | 説明                                                                |
   |--------------|----------------------|---------------------------------------------------------------------|
   | **権限**     | `一般的なアクセス`   | 下記のセクション別权限テーブルで細かく制御する                     |

   **リポジトリのセクションへのアクセスを許可**

   | ユニット           | **設定値**   | 説明                                         |
   |--------------------|--------------|----------------------------------------------|
   | **コード**         | `書き込み`   | Push/Pull を可能にする                       |
   | **イシュー**       | `書き込み`   | バグ報告・タスクの作成・コメントを可能にする |
   | **プルリクエスト** | `書き込み`   | PR の作成・レビューコメントを可能にする      |
   | リリース           | `読み取り`   | 変更不要                                     |
   | Wiki               | `読み取り`   | 変更不要                                     |
   | その他             | `読み取り`   | 変更不要                                     |

   **外部連携（チェックボックス）**

   | フィールド               | **設定値**        | 説明                           |
   |--------------------------|-------------------|--------------------------------|
   | **外部 Wiki へのアクセス** | チェックしない  | 外部 Wiki へのリンクが不要な場合 |
   | **外部イシューへのアクセス** | チェックしない | 外部イシュートラッカーへのリンクが不要な場合 |

   チーム作成後、チームの **"メンバー"** タブ → `developer` のユーザー名を入力して追加します。

4. **Organization 配下にリポジトリを作成する**（`root` / Owner で操作）  
   詳細は後述の「[移行手順](#移行手順-dev-client-コンテナ内で操作)」の手順 4 を参照してください。

---

## Gitea でのリポジトリ閲覧

ブラウザで `http://localhost:3000` を開き、`root` / `Kp7-dJ2-qB5-nM9` でログインします。

### よく使うページへの直リンク

| ページ                     | URL                                             |
|----------------------------|-------------------------------------------------|
| ダッシュボード (トップ)    | http://localhost:3000                           |
| myorg のリポジトリ一覧     | http://localhost:3000/myorg                     |
| ProjectAlpha (push 後)     | http://localhost:3000/myorg/projectalpha        |
| ProjectBeta (push 後)      | http://localhost:3000/myorg/projectbeta         |
| ProjectGamma (push 後)     | http://localhost:3000/myorg/projectgamma        |
| 新規リポジトリ作成         | http://localhost:3000/org/myorg/repo/create     |
| プロフィール設定           | http://localhost:3000/user/settings             |

> **メモ:** リポジトリページは push 後に作成されます。事前に Gitea UI でリポジトリを作成しておく必要があります（後述）。

## 移行手順 (dev-client コンテナ内で操作)

### 1. dev-client コンテナに入る

```bash
docker exec -it dev-client bash
```

コンテナに入ると `git`、`git svn`、`svn` が使える状態になっています。
確認したい場合は `git svn --version` を実行してください。

### 2. Git の設定

```bash
git config --global user.email "you@example.com"
git config --global user.name "Your Name"
git config --global init.defaultBranch main
```

### 3. SVN リポジトリの確認

```bash
# trunk 直下のプロジェクト一覧
svn list svn://svn-server/repo/trunk

# コミットログ
svn log svn://svn-server/repo
```

### 4. Gitea にリポジトリを作成

Organization とユーザーが未作成の場合は先に「[本番想定: Organization を使った構成](#本番想定-organization-を使った構成)」の手順 1〜3 を実施してください。

`root` でログインし、`http://localhost:3000/org/myorg/repo/create` で以下の3つを作成します（オーナーに `myorg` を選択）。

| オーナー | リポジトリ名   |
|----------|----------------|
| `myorg`  | `projectalpha` |
| `myorg`  | `projectbeta`  |
| `myorg`  | `projectgamma` |

> **重要:** "このリポジトリを初期化する" は必ず**チェックを外す**。チェックを入れると `git push` 時に `! [rejected]` エラーになります。

### 5. アクセストークンを発行する（`developer` ユーザーで操作）

本番運用では、パスワードをコマンドに直接書く代わりに **Personal Access Token（PAT）** を使うことを推奨します。

**なぜトークンを使うのか**

- `git push` などの認証に毎回使用する
- パスワードをシェル履歴（`~/.bash_history`）に残さずに済む
- 漏洩しても **そのトークンだけを即座に無効化**できる（パスワード変更不要）
- CI/CD 自動化など用途ごとにスコープを絞ったトークンを発行できる

`developer` でログインし、`http://localhost:3000/user/settings/applications` を開き、**"トークンの生成"** をクリックします。

| フィールド     | **入力値**                              | 説明                                 |
|----------------|-----------------------------------------|--------------------------------------|
| **トークン名** | `git-push`                              | 用途を示す任意の名前                 |
| **権限**       | `リポジトリ` → `読み取り・書き込み`    | Push/Pull に必要な最小権限           |

> 生成されたトークンは**一度しか表示されない**ため、必ずコピーして保存してください。

毎回入力を省略したい場合は `~/.netrc` に保存できます。

```
machine git-server
login developer
password <トークン>
```

### 6. プロジェクトごとに git-svn clone して Gitea にプッシュ

`developer` ユーザーで `myorg` 配下にプッシュします。パスワード部分はトークンに置き換えてください。

ProjectAlpha の場合:

```bash
# trunk/ProjectAlpha だけをクローン (少し時間がかかります)
git svn clone svn://svn-server/repo/trunk/ProjectAlpha ~/ProjectAlpha
cd ~/ProjectAlpha

# 変換結果を確認
git log --oneline --graph   # SVN のコミットが Git コミットに変換されている
git branch                  # main ブランチが表示される

# Gitea にプッシュ (コンテナ内からは git-server ホスト名でアクセス)
git remote add origin http://developer:Dev-Pass-2024@git-server:3000/myorg/projectalpha.git
git push -u origin main
```

ProjectBeta / ProjectGamma も同様:

```bash
git svn clone svn://svn-server/repo/trunk/ProjectBeta  ~/ProjectBeta
cd ~/ProjectBeta
git remote add origin http://developer:Dev-Pass-2024@git-server:3000/myorg/projectbeta.git
git push -u origin main

git svn clone svn://svn-server/repo/trunk/ProjectGamma ~/ProjectGamma
cd ~/ProjectGamma
git remote add origin http://developer:Dev-Pass-2024@git-server:3000/myorg/projectgamma.git
git push -u origin main
```

### 7. Gitea で結果を確認

ブラウザで以下の URL を開いて、コミット履歴・ファイル一覧が反映されていることを確認します。

```
http://localhost:3000/myorg/projectalpha
```

## シャットダウン・リセット

### コンテナを停止するだけ (データは残る)

```bash
docker compose down
```

Gitea のリポジトリデータは named volume に保存されているため、次回 `up` した際も引き継がれます。

### 完全リセット (すべて初期状態に戻す)

```bash
docker compose down -v
```

`-v` を付けると named volume (Gitea のリポジトリデータ含む) も削除されます。
次回 `up --build` すると両サーバーとも初期状態から起動します。

### コンテナごとのリセット挙動まとめ

| コンテナ   | `docker compose down`        | `docker compose down -v` |
|------------|------------------------------|--------------------------|
| svn-server | リセットされる (volume なし) | リセットされる           |
| git-server | 残る (Gitea data volume あり) | リセットされる           |
