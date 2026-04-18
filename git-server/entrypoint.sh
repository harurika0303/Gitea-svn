#!/usr/bin/env bash
set -e

export GIT_UID=${USER_UID:-1000}
export GIT_GID=${USER_GID:-1000}
export GITEA_WORK_DIR="${GITEA_WORK_DIR:-/data}"
export GITEA_CUSTOM="${GITEA_CUSTOM:-/data/gitea}"

# 必要なディレクトリを作成し、所有権を設定
mkdir -p "${GITEA_CUSTOM}/conf" "${GITEA_WORK_DIR}/repositories" /data/ssh
chown -R "${GIT_UID}:${GIT_GID}" "${GITEA_WORK_DIR}"

# git-svn の PATH を優先設定
export PATH="/usr/bin:$PATH"

# ===========================
# Gitea をバックグラウンドで起動
# ===========================
echo "[Gitea] バックグラウンドで起動しています..."
su-exec "${GIT_UID}:${GIT_GID}" /usr/local/bin/gitea web &
GITEA_PID=$!

# ===========================
# Gitea が起動するまで待機 (最大 90 秒)
# ===========================
echo "[Gitea] HTTPサーバー起動待機中..."
READY=false
for i in $(seq 1 45); do
    if curl -sf http://localhost:3000 > /dev/null 2>&1; then
        READY=true
        echo "[Gitea] 起動完了 (${i}回目の試行)"
        break
    fi
    sleep 2
done

if [ "$READY" = false ]; then
    echo "[Gitea] タイムアウト: Gitea の起動に失敗しました"
    kill "$GITEA_PID" 2>/dev/null || true
    exit 1
fi

# ===========================
# 管理者ユーザーを作成 (既存の場合はスキップ)
# ===========================
echo "[Gitea] 管理者ユーザーを設定しています..."
su-exec "${GIT_UID}:${GIT_GID}" /usr/local/bin/gitea admin user create \
    --username root \
    --password 'Kp7-dJ2-qB5-nM9' \
    --email 'admin@gitea.local' \
    --admin \
    --must-change-password=false 2>/dev/null \
    && echo "[Gitea] 管理者ユーザー root を作成しました" \
    || echo "[Gitea] 管理者ユーザー root は既に存在します (スキップ)"

echo ""
echo "[Gitea] ============================================"
echo "[Gitea] 準備完了"
echo "[Gitea] Web UI : http://localhost:3000"
echo "[Gitea] ユーザー: root / Kp7-dJ2-qB5-nM9"
echo "[Gitea] ============================================"
echo ""

# Gitea プロセスを待機 (コンテナのメインプロセス)
wait "$GITEA_PID"
