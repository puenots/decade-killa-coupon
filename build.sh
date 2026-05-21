#!/bin/bash
# DJ別「関係者専用」半額クーポンページを _template.html から生成。
# 既存トークンは README.md から再利用し、URLを固定保持する（冪等）。

set -euo pipefail

cd "$(dirname "$0")"

DJS=("UE" "KEIGO" "HiDE Kawada" "09" "鍋奉行" "SHIMAMU" "Yuuki")

readme_lookup_token() {
  local dj="$1"
  if [[ ! -f README.md ]]; then
    return 1
  fi
  local token
  token=$(awk -F'|' -v dj=" ${dj} " '$2 == dj { gsub(/[ \t]/, "", $3); print $3; exit }' README.md)
  if [[ -n "$token" ]]; then
    echo "$token"
    return 0
  fi
  return 1
}

# 一時ファイルにマッピングを書き出す（macOS bash 3.2 で連想配列が使えないため）
mapping_file=$(mktemp)
trap 'rm -f "$mapping_file"' EXIT

for dj in "${DJS[@]}"; do
  if token=$(readme_lookup_token "$dj"); then
    echo "reuse  ${dj}  ->  x-${token}"
  else
    token=$(openssl rand -hex 3)
    echo "new    ${dj}  ->  x-${token}"
  fi
  printf '%s\t%s\n' "$dj" "$token" >> "$mapping_file"

  dir="x-${token}"
  mkdir -p "$dir"
  sed -e "s|{{DJ_NAME}}|${dj}|g" \
      -e "s|{{TITLE_SUFFIX}}| (${dj})|g" \
      _template.html > "${dir}/index.html"
  echo "wrote  ${dir}/index.html"
done

{
  echo "# DECADE KILLA — 関係者専用半額クーポン"
  echo
  echo "QRコード経由でアクセスする一般用ページ + DJ別の関係者専用URL。"
  echo
  echo "## URL一覧"
  echo
  echo "**一般用（フライヤーQRリンク先）:** https://puenots.github.io/decade-killa-coupon/"
  echo
  echo "**DJ別 関係者専用:**"
  echo
  echo "| DJ | トークン | URL |"
  echo "|----|---------|-----|"
  while IFS=$'\t' read -r dj token; do
    echo "| ${dj} | ${token} | https://puenots.github.io/decade-killa-coupon/x-${token}/ |"
  done < "$mapping_file"
  echo
  echo "## ビルド"
  echo
  echo '```bash'
  echo "./build.sh"
  echo '```'
  echo
  echo "既存トークンは README.md から再利用されるため、再ビルドしてもURLは変わらない。"
} > README.md

echo "wrote  README.md"
