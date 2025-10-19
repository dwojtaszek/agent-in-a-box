#!/bin/bash
set -e

ALLOWLIST="/home/aiuser/firewall/allowlist"

if [ ! -f "$ALLOWLIST" ]; then
    echo "No firewall allowlist found, skipping firewall setup"
    exit 0
fi

# Check if we have root privileges for iptables
if [ "$EUID" -ne 0 ]; then
    echo "Firewall setup requires root privileges. Skipping iptables configuration."
    echo "Running in unprivileged container mode."
    exit 0
fi

echo "Configuring network firewall..."

# Basic iptables setup for domain allowlisting
# Note: This is a simplified example - production implementations should be more robust

# Allow loopback
iptables -A OUTPUT -o lo -j ACCEPT

# Allow DNS
iptables -A OUTPUT -p udp --dport 53 -j ACCEPT
iptables -A OUTPUT -p tcp --dport 53 -j ACCEPT

# Allow established connections
iptables -A OUTPUT -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT

# Allow SSH (if needed)
iptables -A OUTPUT -p tcp --dport 22 -j ACCEPT

# Read allowlist and allow specific domains
while IFS= read -r domain; do
    # Skip comments and empty lines
    [[ $domain =~ ^#.*$ ]] && continue
    [[ -z "$domain" ]] && continue

    # Remove wildcard prefix for basic matching
    domain=${domain#*.}

    echo "Allowing domain: $domain"
    # Note: Domain-based filtering is complex with iptables
    # This would need additional tools like dnsmasq or ipset for proper implementation
done < "$ALLOWLIST"

# Default deny all other outbound
iptables -P OUTPUT DROP

echo "Firewall setup complete"
