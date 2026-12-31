FROM cloudflare/cloudflared:latest

# Uses base image ENTRYPOINT and reads TUNNEL_TOKEN from environment at runtime
CMD ["tunnel", "--no-autoupdate", "run"]
