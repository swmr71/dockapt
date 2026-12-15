#!/bin/bash
set -euo pipefail

: "${REPO_CODENAME:=stable}"
: "${REPO_ARCHS:=amd64 arm64}"
: "${REPO_ORIGIN:=my-apt}"
: "${GPG_EMAIL:=apt@example.com}"

mkdir -p /data/repo/conf /data/public /incoming/done /incoming/failed
install -d -m 700 "$GNUPGHOME"

# 署名鍵は初回だけ作成 (無人で署名するためパスフレーズなし)
if ! gpg --list-secret-keys "<$GPG_EMAIL>" >/dev/null 2>&1; then
    gpg --batch --passphrase '' --quick-gen-key "$REPO_ORIGIN <$GPG_EMAIL>" rsa4096 sign never
fi
fpr=$(gpg --list-secret-keys --with-colons "<$GPG_EMAIL>" | awk -F: '$1=="fpr"{print $10; exit}')
gpg --armor --export "$fpr" > /data/public/key.asc

cat > /data/repo/conf/distributions <<CONF
Origin: $REPO_ORIGIN
Label: $REPO_ORIGIN
Codename: $REPO_CODENAME
Components: main
Architectures: $REPO_ARCHS
SignWith: $fpr
CONF

# パッケージが0件でも apt update できるようにする
repo export

add_package() {
    local deb=$1 opts=()
    # control に Section / Priority が無い場合だけ補う
    [ -n "$(dpkg-deb -f "$deb" Section 2>/dev/null)" ]  || opts+=(-S utils)
    [ -n "$(dpkg-deb -f "$deb" Priority 2>/dev/null)" ] || opts+=(-P optional)

    if repo "${opts[@]}" includedeb "$REPO_CODENAME" "$deb"; then
        mv -f "$deb" /incoming/done/
        echo "added: ${deb##*/}"
    else
        mv -f "$deb" /incoming/failed/
        echo "FAILED: ${deb##*/}" >&2
    fi
}

watch_incoming() {
    declare -A size
    shopt -s nullglob
    while true; do
        for deb in /incoming/*.deb; do
            now=$(stat -c %s "$deb")
            # コピー途中を避けるため、サイズが変わらなくなってから登録
            if [ "${size[$deb]:-}" = "$now" ]; then
                add_package "$deb"
                unset "size[$deb]"
            else
                size[$deb]=$now
            fi
        done
        sleep 3
    done
}

watch_incoming &
exec nginx -g 'daemon off;'
