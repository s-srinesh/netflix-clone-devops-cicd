FROM cloudflare/cloudflared:latest

# Reads TUNNEL_TOKEN from environment at runtime (never baked into image)
ENTRYPOINT ["cloudflared", "tunnel", "--no-autoupdate", "run"]
