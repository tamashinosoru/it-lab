FROM debian:bookworm-slim
RUN apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
    samba samba-ad-provision samba-dsdb-modules samba-vfs-modules winbind \
    smbclient krb5-user bind9-host ca-certificates \
 && rm -rf /var/lib/apt/lists/*
COPY start.sh /start.sh
CMD ["bash", "/start.sh"]
