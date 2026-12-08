#!/usr/bin/env bash
# Restrict inbound HTTP/HTTPS on published Docker ports to Cloudflare edge + tailnet.
# Idempotent: rebuilds the DOCKER-USER chains from scratch on every run.
set -euo pipefail

CF4=(
  173.245.48.0/20 103.21.244.0/22 103.22.200.0/22 103.31.4.0/22
  141.101.64.0/18 108.162.192.0/18 190.93.240.0/20 188.114.96.0/20
  197.234.240.0/22 198.41.128.0/17 162.158.0.0/15 104.16.0.0/13
  104.24.0.0/14 172.64.0.0/13 131.0.72.0/22
)
CF6=(
  2400:cb00::/32 2606:4700::/32 2803:f800::/32 2405:b500::/32
  2405:8100::/32 2a06:98c0::/29 2c0f:f248::/32
)

# ---------- IPv4 ----------
iptables -N DOCKER-USER 2>/dev/null || true
iptables -F DOCKER-USER
iptables -A DOCKER-USER -m conntrack --ctstate ESTABLISHED,RELATED -j RETURN
iptables -A DOCKER-USER -s 100.64.0.0/10 -j RETURN                    # tailnet
iptables -A DOCKER-USER -s 172.16.0.0/12 -j RETURN                    # docker networks
iptables -A DOCKER-USER -s 127.0.0.1/32 -j RETURN
for r in "${CF4[@]}"; do
  iptables -A DOCKER-USER -s "$r" -p tcp -m multiport --dports 80,443 -j RETURN
done
iptables -A DOCKER-USER -p tcp -m multiport --dports 80,443 -j DROP

# ---------- IPv6 ----------
ip6tables -N DOCKER-USER 2>/dev/null || true
ip6tables -F DOCKER-USER
ip6tables -A DOCKER-USER -m conntrack --ctstate ESTABLISHED,RELATED -j RETURN
ip6tables -A DOCKER-USER -s fd7a:115c:a1e0::/48 -j RETURN             # tailnet ULA
ip6tables -A DOCKER-USER -s ::1/128 -j RETURN
for r in "${CF6[@]}"; do
  ip6tables -A DOCKER-USER -s "$r" -p tcp -m multiport --dports 80,443 -j RETURN
done
ip6tables -A DOCKER-USER -p tcp -m multiport --dports 80,443 -j DROP

echo "cf-only-web: applied ($(date -u +%FT%TZ))"
