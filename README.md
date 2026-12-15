# dockapt

reprepro + nginx の自前 apt リポジトリ。

## 起動

    docker compose up -d --build

初回起動時に署名鍵を作成します (数秒〜)。

## パッケージ追加

`packages/` に `.deb` を置くと数秒で登録されます。
成功は `packages/done/`、失敗は `packages/failed/` に移動します。
ログ: `docker compose logs -f`

同じバージョンで中身が違うファイルは失敗します。バージョンを上げてください。

## API (GitHub Actions から登録)

`.env` (Portainer なら環境変数) に `API_TOKEN` を設定すると有効になります。
未設定、または 16 文字未満の場合は無効です。

    openssl rand -hex 32   # トークン作成
    docker compose up -d --build

アップロード:

    curl --fail-with-body -H "Authorization: Bearer $API_TOKEN" \
      --data-binary @hoge.deb https://apt.clusters-prj.com/api/upload

応答: 200 成功 / 400 不正な deb / 401 認証失敗 / 409 登録失敗 / 413 サイズ超過 / 503 API 無効

上限は 200MB です (Cloudflare 経由の場合はプラン側の上限もあります。Free は 100MB)。

### GitHub Actions

パッケージを作る側のリポジトリで、Secrets に `DOCKAPT_URL`
(例: `https://apt.clusters-prj.com`) と `DOCKAPT_TOKEN` を登録します。
次は Release に添付した `.deb` を登録する例です。

```yaml
name: publish-apt
on:
  release:
    types: [published]
permissions:
  contents: read
jobs:
  publish:
    runs-on: ubuntu-latest
    steps:
      - name: Upload .deb to dockapt
        env:
          GH_TOKEN: ${{ github.token }}
          DOCKAPT_URL: ${{ secrets.DOCKAPT_URL }}
          DOCKAPT_TOKEN: ${{ secrets.DOCKAPT_TOKEN }}
        run: |
          gh release download "${{ github.event.release.tag_name }}" \
            --repo "$GITHUB_REPOSITORY" --pattern '*.deb'
          for f in *.deb; do
            curl --fail-with-body -H "Authorization: Bearer $DOCKAPT_TOKEN" \
              --data-binary "@$f" "$DOCKAPT_URL/api/upload"
          done
```

別の workflow が `GITHUB_TOKEN` で作った Release では、この workflow は起動しません。
その場合は、ビルドする workflow の最後に同じ `curl` を入れてください。

## Portainer

Stacks の Repository から追加します (Compose path: `compose.yaml`)。
CE では `PACKAGES_DIR` にホストの絶対パス (例: `/srv/dockapt/packages`) を指定してください。

## 一覧・削除

    docker compose exec apt repo list stable
    docker compose exec apt repo remove stable パッケージ名

## 使う側

    sudo mkdir -p /etc/apt/keyrings
    curl -fsSL https://apt.clusters-prj.com/key.asc | sudo tee /etc/apt/keyrings/clusters-prj.asc >/dev/null

`/etc/apt/sources.list.d/clusters-prj.sources`:

    Types: deb
    URIs: https://apt.clusters-prj.com
    Suites: stable
    Components: main
    Signed-By: /etc/apt/keyrings/clusters-prj.asc

## 設定 (.env)

`PORT` `REPO_ORIGIN` `REPO_CODENAME` `REPO_ARCHS` `GPG_EMAIL` `API_TOKEN` `PACKAGES_DIR`

## 注意

- 署名鍵は `data` ボリュームにあります。`docker compose down -v` で消えます
- 鍵はパスフレーズなしです。ボリュームのバックアップは厳重に扱ってください
- 保持するのは各パッケージの最新版 1 つです

## License

MIT License ([LICENSE](LICENSE))
