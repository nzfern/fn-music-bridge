# Docker deployment

This fork keeps the upstream application source unchanged and adds a Docker deployment that is designed for fnOS.

## Why host networking is required

The management UI and bridge were originally designed as a native fnOS application. Several features intentionally assume that `127.0.0.1` and the machine network interfaces belong to the NAS itself:

- fnOS gateway discovery uses localhost ports.
- the management page detects the NAS LAN address from network interfaces.
- the protocol port can be changed dynamically from the management page.

A normal Docker bridge network breaks those assumptions: localhost becomes the container, the detected IP becomes a Docker subnet address, and a newly selected protocol port is not automatically published. For that reason `docker-compose.yml` uses `network_mode: host`.

## Requirements

- Linux / fnOS host with Docker Compose.
- Official FeiNiu Music installed and running.
- `/var/run/trim_music.socket` must exist on the host.
- Default management/protocol port `14040` must be free. If you change the protocol port from the UI, the new port must also be free on the NAS.

Check the socket before starting:

```bash
ls -l /var/run/trim_music.socket
```

## Start

```bash
cp .env.docker.example .env
docker compose build
docker compose up -d
```

Open:

```text
http://NAS_IP:14040/yinqiao/ui/
```

Client server address is normally:

```text
http://NAS_IP:14040
```

For Subsonic/OpenSubsonic clients, do not append `/rest` unless the client explicitly requires it.

## Persistent data

The Compose file stores application state under `./data`:

- `yinqiao-credentials.enc`
- `yinqiao-credentials.key`
- `yinqiao-settings.json`
- `yinqiao-sessions.enc`

Back up this directory if you want to preserve bound accounts and protocol sessions.

## Management-page Docker compatibility

The container runs both `yinqiao-api` and `yinqiao-service` together and uses host networking. This preserves the native assumptions used by the management page:

1. `127.0.0.1` still refers to the fnOS host network namespace, so gateway detection can reach the same localhost endpoints as the native package.
2. LAN address detection sees the NAS interfaces instead of a `172.x` Docker bridge address.
3. changing the protocol port in the management page works without updating Docker `ports:` mappings, because the service binds directly to the host network namespace.
4. the official FeiNiu Music Unix socket is mounted at the original path expected by the bridge.

## Logs

```bash
docker compose logs -f fn-music-bridge
```

## Update

After pulling newer source into this fork:

```bash
docker compose build --pull
docker compose up -d
```

## Security

The management service listens on the NAS network. Do not expose it directly to the public Internet. Prefer LAN-only access, VPN, or an authenticated HTTPS reverse proxy.

The container currently runs as root because fnOS installations can expose `/var/run/trim_music.socket` with host-specific ownership/group permissions. Running as an unprivileged UID without matching the socket GID can make the bridge fail even though the socket is mounted correctly.
