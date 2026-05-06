# NBM Infrastructure Security — COMP60013

Secure DNS and Web Infrastructure deployment for **New Business Machine Ltd. (NBM)**, an e-commerce platform scaling from 3,000 to 25,000 customers.

---

## Repository Contents

| File | Description |
|------|-------------|
| `setup_nbm_dns_web.sh` | Automated deployment script — installs and configures BIND9 and Nginx |
| `NBM_topology.pkt` | Cisco Packet Tracer logical network simulation |
| `README.md` | Project overview and setup instructions |

---

## System Details

| Item | Detail |
|------|--------|
| Operating System | Ubuntu 22.04 LTS |
| DNS Software | BIND9 9.18.39 (Extended Support) |
| Web Server | Nginx |
| Server IP | 192.168.161.134 |
| Domain | nbm.internal |
| Network | VMware NAT |

---

## What the Script Deploys

### DNS Server — BIND9
- Authoritative DNS server for the `nbm.internal` domain
- **Forward zone** — A records for `www`, `mail`, `db`, `ns1` and a CNAME for `shop`
- **Reverse zone** — PTR record mapping `192.168.161.134` back to `www.nbm.internal`
- Security hardening applied via `named.conf.options`

### Web Server — Nginx
- HTTP server on port 80
- Serves NBM web content at `192.168.161.134`
- Configuration validated with `nginx -t` before deployment

---

## Security Controls

| Control | Configuration | Threat Mitigated |
|---------|--------------|-----------------|
| Recursion restriction | `allow-recursion { 192.168.0.0/16; localhost; }` | DNS amplification attacks |
| Zone transfer disabled | `allow-transfer { none; }` | Zone enumeration by attackers |
| DNSSEC validation | `dnssec-validation auto` | Cache poisoning attacks |
| Nginx low-privilege | Worker process separation | Privilege escalation |

---

## Network Topology (Packet Tracer)

```
Client PC (192.168.161.10)
        |
    Switch0 (Cisco 2960-24TT)
        |
   _____|_____
  |           |
DNS Server   Web Server
(192.168.161.20) (192.168.161.134)
```

| Device | IP Address | Role |
|--------|-----------|------|
| Client PC | 192.168.161.10 | End user (DNS: 192.168.161.20) |
| DNS Server | 192.168.161.20 | Simulated BIND9 |
| Web Server | 192.168.161.134 | HTTP service |

---

## How to Run

```bash
# 1. Clone the repository
git clone https://github.com/0corb1n0/NBM-Infrastructure-Security.git

# 2. Enter the directory
cd NBM-Infrastructure-Security

# 3. Make the script executable
chmod +x setup_nbm_dns_web.sh

# 4. Run the deployment
./setup_nbm_dns_web.sh
```

The script will automatically install all packages, configure DNS and Nginx, validate all configs, and run tests.

---

## Tests Performed

| Test | Command | Expected Result |
|------|---------|----------------|
| BIND9 version | `named -v` | BIND 9.18.39 |
| Zone validation | `named-checkzone nbm.internal` | OK |
| Forward DNS | `dig @127.0.0.1 www.nbm.internal` | A: 192.168.161.134 |
| Reverse DNS | `dig @127.0.0.1 -x 192.168.161.134` | PTR: www.nbm.internal |
| Nginx status | `systemctl status nginx` | active (running) |
| Web local | `curl http://localhost` | NBM Web Server |
| Web remote | `curl http://192.168.161.134` | NBM Web Server |

---

## Limitations

- **DNSSEC zone signing** not implemented — validation only. Zone signing with automated key rollover would be the first production priority
- **TLS / HTTPS** not configured — Let's Encrypt via Certbot required before any customer-facing launch
- **Single server** — a secondary DNS server is needed for production redundancy

---

*COMP60013 IT Infrastructure Security | Academic Year 2024-2025*
