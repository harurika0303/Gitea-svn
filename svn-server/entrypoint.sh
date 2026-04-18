#!/bin/bash
set -e

REPO_PATH="/svn/repo"
TRAC_ENV="/trac/proj"
IMPORT_DIR="/svn-import"

mkdir -p /svn

# ===========================
# SVN リポジトリの初期化
# ===========================
if [ ! -d "$REPO_PATH/format" ]; then
    echo "[SVN] リポジトリを初期化しています..."
    svnadmin create "$REPO_PATH"

    # 匿名アクセス許可 (デモ用)
    cat > "$REPO_PATH/conf/svnserve.conf" << 'EOF'
[general]
anon-access = write
auth-access = write
realm = Multi-Project SVN Repository
EOF

    # trunk/branches/tags 構造を作成し、
    # /svn-import 以下のプロジェクトを trunk/ に配置する
    TMPDIR=$(mktemp -d)
    mkdir -p "$TMPDIR/trunk"
    mkdir -p "$TMPDIR/branches"
    mkdir -p "$TMPDIR/tags"

    if [ -d "$IMPORT_DIR" ]; then
        for proj_dir in "$IMPORT_DIR"/*/; do
            [ -d "$proj_dir" ] || continue
            proj_name=$(basename "$proj_dir")
            echo "[SVN]   プロジェクトを追加: $proj_name"
            cp -r "$proj_dir" "$TMPDIR/trunk/$proj_name"
        done
    fi

    svn import "$TMPDIR" "file://$REPO_PATH" \
        -m "feat: initial import (trunk/branches/tags + multi-projects)" \
        --no-auth-cache --non-interactive

    echo "[SVN] 初期化完了 (最新リビジョン: r$(svnlook youngest $REPO_PATH))"
    echo "[SVN] trunk のディレクトリ:"
    svn list "svn://localhost/repo/trunk" --no-auth-cache --non-interactive 2>/dev/null || \
        svnlook tree "$REPO_PATH" trunk

    rm -rf "$TMPDIR"
fi

# ===========================
# Trac の初期化
# ===========================
if [ ! -d "$TRAC_ENV/conf" ]; then
    echo "[Trac] 環境を初期化しています..."
    mkdir -p /trac

    trac-admin "$TRAC_ENV" initenv "Multi-Project SVN" sqlite:db/trac.db

    # trac.ini に SVN リポジトリを追加 (デフォルトリポジトリ名 = ".")
    cat >> "$TRAC_ENV/conf/trac.ini" << EOF

[repositories]
.dir = $REPO_PATH
.type = svn

[components]
tracopt.versioncontrol.svn.* = enabled
EOF

    # 匿名ユーザーにリポジトリブラウザのアクセスを許可
    trac-admin "$TRAC_ENV" permission add anonymous \
        BROWSER_VIEW LOG_VIEW FILE_VIEW CHANGESET_VIEW \
        TIMELINE_VIEW REPORT_VIEW WIKI_VIEW TICKET_VIEW \
        MILESTONE_VIEW 2>/dev/null || true

    # リポジトリを同期 (デフォルトリポジトリは空文字列で参照)
    trac-admin "$TRAC_ENV" repository resync "" 2>/dev/null || true

    echo "[Trac] 初期化完了"
fi

# ===========================
# svnserve の起動 (バックグラウンド)
# ===========================
echo "[SVN] svnserve を起動しています (ポート 3690)..."
echo "[SVN] リポジトリ URL: svn://svn-server/repo"
# -d: daemon モード, --foreground: フォーク無し (バックグラウンドで実行)
svnserve -d --foreground --root /svn &

# ===========================
# tracd の起動 (フォアグラウンド / コンテナのメインプロセス)
# ===========================
echo "[Trac] tracd を起動しています (ポート 8080)..."
echo "[Trac] URL: http://localhost:8080/proj"
exec tracd --port 8080 --hostname 0.0.0.0 "$TRAC_ENV"
