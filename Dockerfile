FROM debian:trixie-slim

RUN apt-get update \
 && apt-get install -y --no-install-recommends reprepro gnupg nginx-light python3-minimal libpython3-stdlib \
 && rm -rf /var/lib/apt/lists/*

ENV GNUPGHOME=/data/gnupg

COPY nginx.conf /etc/nginx/sites-available/default
COPY --chmod=755 entrypoint.sh /usr/local/bin/entrypoint.sh
COPY --chmod=755 repo.sh /usr/local/bin/repo
COPY --chmod=755 add-deb.sh /usr/local/bin/add-deb
COPY --chmod=755 api.py /usr/local/bin/api.py

RUN ln -sf /dev/stdout /var/log/nginx/access.log \
 && ln -sf /dev/stderr /var/log/nginx/error.log

EXPOSE 80
ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
