# reverse-proxy

[Traefik](https://traefik.io/traefik/) reverse proxy for all web projects on my server. It is the only container with the public ports 80 and 443. It gets the Let's Encrypt certificates and forwards each subdomain to its container.

## Structure

```
Dockerfile                         Traefik image with the configuration built in
docker-compose-reverse-proxy.yml   Container, ports and the certificate volume
traefik.yml                        Entrypoints, HTTP to HTTPS redirect, Let's Encrypt, Docker labels
dynamic/
└── middlewares.yml                Security headers for every site, TLS 1.3 minimum
```

## Configuration

### Add a project

1. Add a CNAME record `myproject` that points to `fynn-koch.de`.
2. Wait until `ping myproject.fynn-koch.de` answers with the server IP.
3. In the compose file of the project, join `proxy-net`, publish no ports and add the labels:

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

4. Start the Jenkins job of the project. Traefik gets the certificate when the container starts. You restart nothing else.

Use a router name (`myproject`) that no other project uses. Set the port to the port that the container listens on.

## Deployment

1. Create the network that all projects share, once per server: `sudo docker network create proxy-net`.
2. Start the Jenkins job of this repo. It builds the image and restarts Traefik.

To update Traefik, change the version in the `Dockerfile`, push and start the job.

## Decisions

**Routing in each project.** This repo has no routes. Each project sets its subdomain with labels in its own compose file. Traefik reads them from the Docker socket when the container starts.

**Configuration in the image.** The `Dockerfile` copies `traefik.yml` and `dynamic/` into the image. A change goes live only with a new build, so Traefik does not watch the files.

**Certificates in a volume.** The volume `reverse-proxy-letsencrypt` keeps the certificates between builds. If you delete it, Traefik requests new certificates.

**TLS 1.3 only.** The proxy rejects TLS 1.2 and older. Post-quantum key exchange (X25519MLKEM768) needs TLS 1.3, and Traefik 3.8 offers it by default.

**Alias headers removed.** `aliasHeadersStrategy: delete` drops request headers that alias a header name Traefik manages.
