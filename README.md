# git-svn ハンズオン環境 (Gitea 版)

SVN サーバー (Trac + svnserve) と Git サーバー (Gitea) の 2 コンテナ構成で、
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
└── git-server/                  # Gitea + git-svn
    ├── Dockerfile
    └── entrypoint.sh
```

### コンテナの役割

| コンテナ   | イメージ                 | ポート      | 役割                              |
|------------|--------------------------|-------------|-----------------------------------|
| svn-server | Debian Bookworm + Trac   | 3690 / 8080 | SVN リポジトリ公開 + Trac Web UI  |
| git-server | Gitea + git-svn          | 3000 / 2222 | Gitea Web UI + git-svn 実行環境   |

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
| **メール設定**                   | 空欄のまま（デモ環境ではメール不要）                                             |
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

#### どのユーザーで作るべきか？

| 用途           | 推奨オーナー                     | 理由                                                                                       |
|----------------|----------------------------------|--------------------------------------------------------------------------------------------|
| **デモ・学習** | `root`（本環境）                 | 手順がシンプルで追加設定不要                                                               |
| **本番・チーム運用** | **専用の一般ユーザー**      | `root` は全設定を変更できる管理者。リポジトリ用途には権限を絞った別ユーザーが望ましい      |

> **本環境はデモ用途のため `root` で作成します。**  
> 本番運用を想定する場合は、後述の「一般ユーザーの作成」を先に行ってください。

#### 一般ユーザーの作成 (本番運用向け・任意)

右上の **root アイコン** → **"サイト管理"** → **"アイデンティティとアクセス"** → **"ユーザーアカウント"** → **"ユーザーアカウントの追加"** から作成できます。  
または以下の URL に直接アクセスします。  
`http://localhost:3000/-/admin/users/new`

| フィールド           | 設定例             | 説明                                        |
|----------------------|--------------------|---------------------------------------------|
| **ユーザー名**       | `developer`        | リポジトリ URL に使われる (`/developer/...`) |
| **メールアドレス**   | `dev@gitea.local`  | 任意                                        |
| **パスワード**       | 任意               |                                             |
| **管理者にする**     | **チェックしない** | 一般ユーザーとして作成する                  |

一般ユーザーで作成した場合、push コマンドのユーザー名・パスワードもそのユーザーのものに変更してください。

---

`http://localhost:3000/repo/create` を開きます。
SVN → Git 移行前に、プッシュ先として **空のリポジトリ** を作成しておく必要があります。

| フィールド                        | **入力値**                                                       |
|-----------------------------------|------------------------------------------------------------------|
| **オーナー**                      | `root`（デモ環境）または作成した一般ユーザー                    |
| **リポジトリ名**                  | `projectalpha` / `projectbeta` / `projectgamma`（すべて小文字）|
| **公開 / 非公開**                 | `非公開`（デモ環境では任意）                                    |
| **説明**                          | 任意のテキスト                                                   |
| **このリポジトリを初期化する**    | **チェックを外す**（空リポジトリにしないと push が失敗する）    |
| **.gitignore / ライセンス**       | 「なし」のまま（初期化しないので不要）                          |
| **デフォルトブランチ**            | `main`                                                           |

> **重要:** "このリポジトリを初期化する" にチェックを入れると `git push` 時に
> `! [rejected] main -> main (fetch first)` エラーが発生します。  
> 必ず **チェックなし** で作成してください。

### アクセストークンの発行 (オプション)

パスワードをコマンドに直接書きたくない場合、Personal Access Token を使用できます。

`http://localhost:3000/user/settings/applications` を開き、**"トークンの生成"** をクリックします。

| フィールド       | 説明                                                  |
|------------------|-------------------------------------------------------|
| **トークン名**   | 用途を示す任意の名前（例: `git-svn-migration`）      |
| **権限**         | `リポジトリ` → 読み取り・書き込み を選択             |

生成されたトークンは一度しか表示されないため、必ずコピーして保存してください。  
使用時はパスワード部分をトークンに置き換えます。

```bash
git remote add origin http://root:<トークン>@git-server:3000/root/projectalpha.git
```

---

## Gitea でのリポジトリ閲覧

ブラウザで `http://localhost:3000` を開き、`root` / `Kp7-dJ2-qB5-nM9` でログインします。

### よく使うページへの直リンク

| ページ                     | URL                                             |
|----------------------------|-------------------------------------------------|
| ダッシュボード (トップ)    | http://localhost:3000                           |
| root のリポジトリ一覧      | http://localhost:3000/root                      |
| ProjectAlpha (push 後)     | http://localhost:3000/root/projectalpha         |
| ProjectBeta (push 後)      | http://localhost:3000/root/projectbeta          |
| ProjectGamma (push 後)     | http://localhost:3000/root/projectgamma         |
| 新規リポジトリ作成         | http://localhost:3000/repo/create               |
| プロフィール設定           | http://localhost:3000/user/settings             |

> **メモ:** リポジトリページは push 後に作成されます。事前に Gitea UI でリポジトリを作成しておく必要があります（後述）。

## 移行手順 (git-server コンテナ内で操作)

### 1. git-server コンテナに入る

```bash
docker exec -it git-server bash
```

コンテナに入ると `git` および `git svn` が自動で使える状態になっています。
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

ブラウザで `http://localhost:3000` を開き、root でログイン後、各プロジェクト用のリポジトリを作成します。

例: `root / projectalpha`、`root / projectbeta`、`root / projectgamma`

> **メモ:** Gitea のリポジトリ作成時は "Initialize this repository" のチェックを外して空のリポジトリにしてください。

### 5. プロジェクトごとに git-svn clone して Gitea にプッシュ

ProjectAlpha の場合:

```bash
# trunk/ProjectAlpha だけをクローン (少し時間がかかります)
git svn clone svn://svn-server/repo/trunk/ProjectAlpha ~/ProjectAlpha

cd ~/ProjectAlpha

# 変換結果を確認
git log --oneline --graph   # SVN のコミットが Git コミットに変換されている
git branch                  # main ブランチが表示される

# Gitea にプッシュ (コンテナ内からは git-server ホスト名でアクセス)
git remote add origin http://root:Kp7-dJ2-qB5-nM9@git-server:3000/root/projectalpha.git
git push -u origin main
```

ProjectBeta / ProjectGamma も同様:

```bash
git svn clone svn://svn-server/repo/trunk/ProjectBeta  ~/ProjectBeta
cd ~/ProjectBeta
git remote add origin http://root:Kp7-dJ2-qB5-nM9@git-server:3000/root/projectbeta.git
git push -u origin main

git svn clone svn://svn-server/repo/trunk/ProjectGamma ~/ProjectGamma
cd ~/ProjectGamma
git remote add origin http://root:Kp7-dJ2-qB5-nM9@git-server:3000/root/projectgamma.git
git push -u origin main
```

### 6. Gitea で結果を確認

ブラウザで以下の URL を開いて、コミット履歴・ファイル一覧が反映されていることを確認します。

```
http://localhost:3000/root/projectalpha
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
