# margaret on Docker

There is no published image, so the container is built from this repository.

## With Docker Compose

[docker-compose.yml](../docker-compose.yml) runs margaret and a Postgres database together. It needs two values from you:

```sh
export POSTGRES_PASSWORD=$(openssl rand -hex 16)
export SECRET_TOKEN=$(openssl rand -hex 32)
docker compose up -d --build
```

Give it a few seconds to run the database migrations, then visit `http://localhost:8080`.

To keep those values across restarts, put them in a `.env` file next to `docker-compose.yml` instead of exporting them. That file is ignored by git.

## Manual setup

1. Build the image:

   ```sh
   docker build -t margaret .
   ```

2. Create a network so the two containers can talk to each other:

   ```sh
   docker network create --driver bridge margaret
   ```

3. Start Postgres:

   ```sh
   docker run --detach \
       --name margaret-postgres \
       --restart always \
       --volume margaret-data:/var/lib/postgresql/data \
       --net margaret \
       -e POSTGRES_USER=margaret \
       -e POSTGRES_PASSWORD=myPassword \
       -e POSTGRES_DB=margaret \
       postgres:16-alpine
   ```

4. Start margaret:

   ```sh
   docker run --detach \
       --name margaret \
       --net margaret \
       --restart always \
       -e PORT=8080 \
       -e DATABASE_URL=postgres://margaret:myPassword@margaret-postgres/margaret \
       -e SECRET_TOKEN=$(openssl rand -hex 32) \
       -p 127.0.0.1:8080:8080 \
       margaret
   ```

## Settings

| Variable | Default | Meaning |
|---|---|---|
| `DATABASE_URL` | none, required | Postgres connection URL |
| `SECRET_TOKEN` | random on each start | Session signing secret; set it so logins survive a restart |
| `PORT` | `8080` | Port the web server listens on |
| `FETCH_INTERVAL_MINUTES` | `5` | Minutes between feed fetches |
| `CLEANUP_INTERVAL_HOURS` | `0` (off) | Hours between deletions of old read, unstarred stories |
| `CLEANUP_AFTER_DAYS` | `30` | Age at which those stories are deleted |
| `LOCALE` | `en` | Interface language |
| `ENFORCE_SSL` | unset | Set to `true` to redirect all requests to HTTPS |

## Reverse proxy

For anything beyond your own machine, put a reverse proxy with TLS in front of the container.

Caddy (https://caddyserver.com/):

```
margaret.example.org {
	reverse_proxy localhost:8080
}
```

Nginx (https://nginx.org/):

```
server {
        listen      80;
        listen      [::]:80;
        server_name margaret.example.org;
        return 301 https://$host$request_uri;
}

server {
        listen      443 ssl http2;
        listen      [::]:443 ssl http2;
        server_name margaret.example.org;

        ssl_certificate     ssl/fullchain.pem;
        ssl_certificate_key ssl/privatekey.pem;

        location / {
                proxy_pass  http://localhost:8080;
                proxy_http_version 1.1;
                proxy_set_header Host $http_host;
                proxy_set_header X-Forwarded-Proto $scheme;
                proxy_set_header X-Forwarded-For $remote_addr;
                proxy_set_header X-Forwarded-Port $server_port;
        }
}
```
