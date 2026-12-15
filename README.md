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

`PORT` `REPO_ORIGIN` `REPO_CODENAME` `REPO_ARCHS` `GPG_EMAIL`

## 注意

- 署名鍵は `data` ボリュームにあります。`docker compose down -v` で消えます
- 鍵はパスフレーズなしです。ボリュームのバックアップは厳重に扱ってください
- 保持するのは各パッケージの最新版 1 つです

## License

MIT License ([LICENSE](LICENSE))
