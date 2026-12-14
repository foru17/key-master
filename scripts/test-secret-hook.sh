#!/usr/bin/env bash
set -euo pipefail

fail() {
  echo "FAIL: $1" >&2
  exit 1
}

command -v gitleaks >/dev/null 2>&1 || fail '缺少 gitleaks / gitleaks required'
root=$(cd "$(dirname "$0")/.." && pwd)
repo=$(mktemp -d "$root/.secret-hook.XXXXXXXX")
trap 'rm -rf "$repo"' EXIT

# Keep the test index independent even when invoked from a Git hook.
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_COMMON_DIR GIT_OBJECT_DIRECTORY GIT_ALTERNATE_OBJECT_DIRECTORIES
cd "$repo"
git init -q --template=
mkdir -p .git/hooks
cp "$root/.githooks/pre-commit" .git/hooks/pre-commit

node -e '
  const { randomInt } = require("node:crypto");
  const alphabet = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789";
  const suffix = Array.from({ length: 36 }, () => alphabet[randomInt(alphabet.length)]);
  console.log("gh" + "p_" + suffix.join(""));
' > sample.txt
git add -- sample.txt
if .git/hooks/pre-commit >/dev/null 2>&1; then
  fail '未拦截模拟密钥 / fake token accepted'
fi
echo 'PASS: 已拦截模拟密钥 / fake token rejected'

git rm -q --cached -- sample.txt
echo 'Hello, world!' > clean.txt
git add -- clean.txt
.git/hooks/pre-commit >/dev/null 2>&1 || fail '无害文件被拦截 / clean file rejected'
echo 'PASS: 无害文件已放行 / clean file accepted'
