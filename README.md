# reverse-proxy

[Traefik](https://traefik.io/traefik/) reverse proxy for all web projects on my server. It is the only
container with the public ports 80 and 443, requests and renews the Let's Encrypt certificates on its
own and forwards each subdomain to its container.

```
Internet (80/443)
        │
        ▼
traefik ──► Docker network "proxy-net"
        ├── fynn-koch.de, www.fynn-koch.de  → fynn-koch-landingpage
        ├── dance-school.fynn-koch.de       → dance-school-ui
        ├── resume.fynn-koch.de             → resume-ui
        ├── shikaku.fynn-koch.de            → shikaku
        ├── status.fynn-koch.de             → status-ui
        └── meals.fynn-koch.de              → mealplan-ui
```

Routing is not configured in this repo. Every project describes its own subdomain with labels in its
docker-compose file, Traefik picks them up as soon as the container starts.

## Files

| File                               | Content                                                           |
| ---------------------------------- | ----------------------------------------------------------------- |
| `Dockerfile`                       | Traefik image with the configuration below built in               |
| `docker-compose-reverse-proxy.yml` | Container, ports, volume `reverse-proxy-letsencrypt`              |
| `traefik.yml`                      | Entrypoints, HTTP to HTTPS redirect, Let's Encrypt, Docker labels |
| `dynamic/middlewares.yml`          | Security headers for every site, TLS 1.2 minimum                  |

## Adding a new project

1. **DNS:** add a CNAME record `myproject` pointing to `fynn-koch.de` and wait until
   `ping myproject.fynn-koch.de` answers with the server IP.
2. **docker-compose:** join `proxy-net`, publish no ports and add the labels:

   ```yaml
   services:
     myproject-ui:
       build: .
       container_name: myproject-ui
       networks:
         - proxy-net
       labels:
         - traefik.enable=true
         - traefik.http.routers.myproject.rule=Host(`myproject.fynn-koch.de`)
         - traefik.http.routers.myproject.entrypoints=websecure
         - traefik.http.routers.myproject.tls.certresolver=letsencrypt
         - traefik.http.services.myproject.loadbalancer.server.port=80
       restart: unless-stopped

   networks:
     proxy-net:
       name: proxy-net
       external: true
   ```

   The router name (`myproject`) must be unique across all projects. The port is the port the
   container listens on internally.

3. **Deploy:** build the project in Jenkins. Traefik requests the certificate on the first request,
   nothing else has to be restarted.

## First setup on a server

The network is shared by all projects and created once:

```bash
sudo docker network create proxy-net
```

Then build the Jenkins job of this repo. Certificates live in the Docker volume
`reverse-proxy-letsencrypt`, deleting it only makes Traefik request them again.

To update Traefik, change the version in the `Dockerfile`, push and build.
