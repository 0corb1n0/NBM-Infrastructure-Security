#!/bin/bash
# ============================================================
# NBM Infrastructure Setup Script
# COMP60013 - IT Infrastructure Security
# Deploys BIND9 DNS Server + Nginx Web Server on Ubuntu 22.04
# Domain: nbm.internal | Server IP: 192.168.161.134
# ============================================================

DOMAIN="nbm.internal"
SERVER_IP="192.168.161.134"
REVERSE_ZONE="161.168.192.in-addr.arpa"

echo "============================================================"
echo " NBM Infrastructure Deployment"
echo " Domain: $DOMAIN | IP: $SERVER_IP"
echo "============================================================"

# Step 1: Install packages
echo "[1/8] Installing BIND9 and Nginx..."
sudo apt update
sudo apt install -y bind9 bind9utils dnsutils nginx curl

# Step 2: Backup existing config
echo "[2/8] Backing up existing BIND9 config..."
sudo cp /etc/bind/named.conf.local /etc/bind/named.conf.local.bak
sudo cp /etc/bind/named.conf.options /etc/bind/named.conf.options.bak

# Step 3: Zone declarations
echo "[3/8] Writing zone declarations..."
sudo tee /etc/bind/named.conf.local > /dev/null <<EOF
zone "$DOMAIN" {
    type master;
    file "/etc/bind/db.$DOMAIN";
};

zone "$REVERSE_ZONE" {
    type master;
    file "/etc/bind/db.192";
};
EOF

# Step 4: Forward zone file
echo "[4/8] Creating forward zone file..."
sudo tee /etc/bind/db.$DOMAIN > /dev/null <<EOF
\$TTL 604800
@   IN  SOA ns1.$DOMAIN. admin.$DOMAIN. (
            1         ; Serial
            604800    ; Refresh
            86400     ; Retry
            2419200   ; Expire
            604800 )  ; Negative Cache TTL

@    IN  NS   ns1.$DOMAIN.
ns1  IN  A    $SERVER_IP
@    IN  A    $SERVER_IP
www  IN  A    $SERVER_IP
mail IN  A    $SERVER_IP
db   IN  A    $SERVER_IP
shop IN  CNAME www.$DOMAIN.
EOF

# Step 5: Reverse zone file
echo "[5/8] Creating reverse zone file..."
sudo tee /etc/bind/db.192 > /dev/null <<EOF
\$TTL 604800
@   IN  SOA ns1.$DOMAIN. admin.$DOMAIN. (
            1         ; Serial
            604800    ; Refresh
            86400     ; Retry
            2419200   ; Expire
            604800 )  ; Negative Cache TTL

@   IN  NS   ns1.$DOMAIN.
134 IN  PTR  www.$DOMAIN.
EOF

# Step 6: Security options
echo "[6/8] Applying security configuration..."
sudo tee /etc/bind/named.conf.options > /dev/null <<EOF
options {
    directory "/var/cache/bind";

    // Restrict recursion to internal network only
    // Prevents DNS amplification attacks
    recursion yes;
    allow-recursion { 192.168.0.0/16; localhost; };

    // Disable zone transfers — prevents zone enumeration
    allow-transfer { none; };

    // Listen on all interfaces
    listen-on { any; };
    listen-on-v6 { any; };

    // Enable DNSSEC validation — protects against cache poisoning
    dnssec-validation auto;

    auth-nxdomain no;
};
EOF

# Step 7: Validate and restart BIND9
echo "[7/8] Validating DNS configuration..."
sudo named-checkconf
sudo named-checkzone $DOMAIN /etc/bind/db.$DOMAIN
sudo named-checkzone $REVERSE_ZONE /etc/bind/db.192

echo "Restarting BIND9..."
sudo systemctl restart bind9
sudo systemctl enable bind9

# Step 8: Configure and restart Nginx
echo "[8/8] Configuring Nginx web server..."
sudo tee /etc/nginx/sites-available/default > /dev/null <<EOF
server {
    listen 80 default_server;
    listen [::]:80 default_server;

    root /var/www/html;
    index index.html;

    server_name _;

    location / {
        try_files \$uri \$uri/ =404;
    }
}
EOF

echo "<h1>NBM Web Server - $SERVER_IP</h1>" | sudo tee /var/www/html/index.html > /dev/null

sudo nginx -t
sudo systemctl restart nginx
sudo systemctl enable nginx

# Final tests
echo ""
echo "============================================================"
echo " Running Tests"
echo "============================================================"
echo "Forward DNS:"
dig @127.0.0.1 www.$DOMAIN

echo "Reverse DNS:"
dig @127.0.0.1 -x $SERVER_IP

echo "Web server (local):"
curl http://localhost

echo "Web server (IP):"
curl http://$SERVER_IP

echo ""
echo "============================================================"
echo " Setup Complete"
echo " Take screenshots of all test outputs for your report."
echo "============================================================"
