FROM traefik:v3.8.2

COPY traefik.yml /etc/traefik/traefik.yml
COPY dynamic /etc/traefik/dynamic
