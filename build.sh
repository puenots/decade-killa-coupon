#!/bin/bash
# DJ別ページを生成する。
# - 半額クーポン (関係者専用): _template.html        → x-${token}/
# - フリーゲスト枠            : _template_free.html  → xf-${token}/
# - 女性限定クーポン (¥1,500) : _template_women.html → xw-${token}/
# 既存トークンは README.md から再利用し、URLを固定保持する（冪等）。

set -euo pipefail

cd "$(dirname "$0")"

DJS=("UE" "KEIGO" "HiDE Kawada" "09" "鍋奉行" "SHIMAMU" "Yuuki")
FREE_DJS=("HiDE Kawada" "UE")
WOMEN_DJS=("UE")

# README.md から token を再利用する。prefix で半額(x) / フリー(xf)を区別。
readme_lookup_token() {
  local dj="$1"
  local prefix="$2"
  if [[ ! -f README.md ]]; then
    return 1
  fi
  local token
  token=$(awk -F'|' -v dj=" ${dj} " -v p="/${prefix}-" '
    $2 == dj && index($4, p) {
      gsub(/[ \t]/, "", $3)
      print $3
      exit
    }
  ' README.md)
  if [[ -n "$token" ]]; then
    echo "$token"
    return 0
  fi
  return 1
}

# (dj, token) を1行ずつ書く一時ファイル（macOS bash 3.2 で連想配列が使えないため）
half_map=$(mktemp)
free_map=$(mktemp)
women_map=$(mktemp)
trap 'rm -f "$half_map" "$free_map" "$women_map"' EXIT

generate() {
  local dj="$1"
  local prefix="$2"
  local template="$3"
  local map_file="$4"

  local token
  if token=$(readme_lookup_token "$dj" "$prefix"); then
    echo "reuse  ${dj}  ->  ${prefix}-${token}"
  else
    token=$(openssl rand -hex 3)
    echo "new    ${dj}  ->  ${prefix}-${token}"
  fi
  printf '%s\t%s\n' "$dj" "$token" >> "$map_file"

  local dir="${prefix}-${token}"
  mkdir -p "$dir"
  sed -e "s|{{DJ_NAME}}|${dj}|g" \
      -e "s|{{TITLE_SUFFIX}}| (${dj})|g" \
      "$template" > "${dir}/index.html"
  echo "wrote  ${dir}/index.html"
}

for dj in "${DJS[@]}"; do
  generate "$dj" "x" "_template.html" "$half_map"
done

for dj in "${FREE_DJS[@]}"; do
  generate "$dj" "xf" "_template_free.html" "$free_map"
done

for dj in "${WOMEN_DJS[@]}"; do
  generate "$dj" "xw" "_template_women.html" "$women_map"
done

{
  echo "# DECADE KILLA — 関係者専用URL一覧"
  echo
  echo "QRコード経由でアクセスする一般用ページ + DJ別の関係者専用URL。"
  echo
  echo "## URL一覧"
  echo
  echo "**一般用（フライヤーQRリンク先）:** https://puenots.github.io/decade-killa-coupon/"
  echo
  echo "**DJ別 半額クーポン（関係者専用）:**"
  echo
  echo "| DJ | トークン | URL |"
  echo "|----|---------|-----|"
  while IFS=$'\t' read -r dj token; do
    echo "| ${dj} | ${token} | https://puenots.github.io/decade-killa-coupon/x-${token}/ |"
  done < "$half_map"
  echo
  echo "**DJ別 フリーゲスト枠:**"
  echo
  echo "| DJ | トークン | URL |"
  echo "|----|---------|-----|"
  while IFS=$'\t' read -r dj token; do
    echo "| ${dj} | ${token} | https://puenots.github.io/decade-killa-coupon/xf-${token}/ |"
  done < "$free_map"
  echo
  echo "**DJ別 女性限定クーポン (¥1,500):**"
  echo
  echo "| DJ | トークン | URL |"
  echo "|----|---------|-----|"
  while IFS=$'\t' read -r dj token; do
    echo "| ${dj} | ${token} | https://puenots.github.io/decade-killa-coupon/xw-${token}/ |"
  done < "$women_map"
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
