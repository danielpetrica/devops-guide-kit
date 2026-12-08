# Secrets for the edge stack. Mode 600, owned by the deploy user, never in git.
#
# dashboard.htpasswd
#   printf '%s\n' "$(openssl rand -base64 24 | tr -d '/+=' | head -c 20)" > /tmp/dash.pass
#   htpasswd -nbB admin "$(cat /tmp/dash.pass)" > /srv/traefik/secrets/dashboard.htpasswd
#   rm -f /tmp/dash.pass
#   chmod 600 /srv/traefik/secrets/dashboard.htpasswd
#
# crowdsec-lapi-key
#   docker exec traefik-crowdsec-1 cscli bouncers add traefik --output raw \
#     > /srv/traefik/secrets/crowdsec-lapi-key
#   chmod 600 /srv/traefik/secrets/crowdsec-lapi-key
#
# turnstile-secret-key
#   Cloudflare dashboard -> Turnstile -> your widget -> secret key.
#   chmod 600 /srv/traefik/secrets/turnstile-secret-key
#
# ACME DNS token is NOT stored here. It is read from .env as
# CLOUDFLARE_DNS_API_TOKEN because lego reads environment variables, not files.
