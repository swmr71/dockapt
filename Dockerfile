FROM debian:trixie-slim

RUN apt-get update \
 && apt-get install -y --no-install-recommends reprepro gnupg nginx-light \
 && rm -rf /var/lib/apt/lists/*

ENV GNUPGHOME=/data/gnupg

COPY nginx.conf /etc/nginx/sites-available/default
COPY --chmod=755 entrypoint.sh /usr/local/bin/entrypoint.sh
COPY --chmod=755 repo.sh /usr/local/bin/repo

RUN ln -sf /dev/stdout /var/log/nginx/access.log \
 && ln -sf /dev/stderr /var/log/nginx/error.log

EXPOSE 80
ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
