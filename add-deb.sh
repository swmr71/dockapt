#!/bin/bash
# .deb を1つリポジトリに登録する (packages/ 監視と API の共通処理)
set -u
deb=$1
opts=()
# control に Section / Priority が無い場合だけ補う
[ -n "$(dpkg-deb -f "$deb" Section 2>/dev/null)" ]  || opts+=(-S utils)
[ -n "$(dpkg-deb -f "$deb" Priority 2>/dev/null)" ] || opts+=(-P optional)

exec repo "${opts[@]}" includedeb "${REPO_CODENAME:-stable}" "$deb"
