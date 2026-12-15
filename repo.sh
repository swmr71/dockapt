#!/bin/sh
# reprepro のラッパー。例: repo list stable
exec reprepro -b /data/repo --outdir /data/public --waitforlock 6 "$@"
