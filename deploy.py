#!/usr/bin/env python3
"""
Patel Poultry Farm — Live Deployment Script

Usage:
    python3 deploy.py --domain patel.mepant.com          # Full deploy with SSL
    python3 deploy.py --domain patel.mepant.com --email admin@mepant.com  # Custom email
    python3 deploy.py --down                              # Tear down (keeps volumes)
    python3 deploy.py --reset --domain patel.mepant.com   # Wipe + fresh deploy
    python3 deploy.py --renew                             # Renew SSL cert + reload nginx
"""

import os
import shutil
import subprocess
import sys
import time

COMPOSE_FILE = "docker-compose.live.yml"
ENV_TEMPLATE = ".env.live"
ENV_FILE = ".env"
DUMP_FILE = "dumps/full_dump.sql"
DB_USER = "farmops"
DB_NAME = "farmops"
NGINX_CONF = "nginx/nginx.conf"


def run(cmd, check=True, capture=False):
    print(f"  > {cmd}")
    return subprocess.run(cmd, shell=True, check=check, capture_output=capture, text=True)


def ensure_env():
    if not os.path.exists(ENV_FILE):
        if os.path.exists(ENV_TEMPLATE):
            shutil.copy(ENV_TEMPLATE, ENV_FILE)
            print(f"  Created {ENV_FILE} from {ENV_TEMPLATE}")
        else:
            print("  ERROR: No .env or .env.live found.")
            sys.exit(1)


def install_certbot():
    result = run("which certbot", check=False, capture=True)
    if result.returncode == 0:
        return
    print("  Installing certbot...")
    if os.path.exists("/usr/bin/dnf"):
        run("dnf install -y certbot", check=False)
    elif os.path.exists("/usr/bin/apt-get"):
        run("apt-get update -qq && apt-get install -y certbot", check=False)
    else:
        run("pip3 install certbot", check=False)


def obtain_cert(domain, email):
    cert_path = f"/etc/letsencrypt/live/{domain}/fullchain.pem"
    if os.path.exists(cert_path):
        print(f"  Certificate already exists for {domain}")
        return

    print(f"  Obtaining SSL certificate for {domain}...")
    email_flag = f"--email {email}" if email else "--register-unsafely-without-email"

    run(
        f"certbot certonly --standalone --non-interactive --agree-tos "
        f"{email_flag} -d {domain} "
        f"--preferred-challenges http",
        check=True
    )


def renew_cert():
    print("  Renewing SSL certificates...")
    result = run("certbot renew --quiet", check=False, capture=True)
    if result.returncode == 0:
        print("  Renewal check complete.")
        run(f"docker compose -f {COMPOSE_FILE} exec nginx nginx -s reload", check=False)
        print("  Nginx reloaded.")
    else:
        print(f"  Renewal failed: {result.stderr}")


def setup_nginx_conf_http_only(domain):
    conf = (
        "server {\n"
        "    listen 80;\n"
        f"    server_name {domain};\n"
        "\n"
        "    location /.well-known/acme-challenge/ {\n"
        "        root /var/www/certbot;\n"
        "    }\n"
        "\n"
        "    location /api/ {\n"
        "        proxy_pass http://backend:8080/;\n"
        "        proxy_set_header Host $host;\n"
        "        proxy_set_header X-Real-IP $remote_addr;\n"
        "        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;\n"
        "        proxy_set_header X-Forwarded-Proto $scheme;\n"
        "        proxy_http_version 1.1;\n"
        "    }\n"
        "\n"
        "    location / {\n"
        "        root /usr/share/nginx/html;\n"
        "        try_files $uri $uri/ /index.html;\n"
        "    }\n"
        "}\n"
    )
    os.makedirs("nginx", exist_ok=True)
    with open(NGINX_CONF, "w") as f:
        f.write(conf)
    print(f"  Wrote HTTP-only {NGINX_CONF}")


def setup_nginx_conf_ssl(domain):
    conf = (
        "server {\n"
        "    listen 80;\n"
        f"    server_name {domain};\n"
        "\n"
        "    location /.well-known/acme-challenge/ {\n"
        "        root /var/www/certbot;\n"
        "    }\n"
        "\n"
        "    location / {\n"
        "        return 301 https://$host$request_uri;\n"
        "    }\n"
        "}\n"
        "\n"
        "server {\n"
        "    listen 443 ssl;\n"
        "    http2 on;\n"
        f"    server_name {domain};\n"
        "\n"
        f"    ssl_certificate     /etc/letsencrypt/live/{domain}/fullchain.pem;\n"
        f"    ssl_certificate_key /etc/letsencrypt/live/{domain}/privkey.pem;\n"
        "\n"
        "    ssl_protocols TLSv1.2 TLSv1.3;\n"
        "    ssl_ciphers ECDHE-ECDSA-AES128-GCM-SHA256:ECDHE-RSA-AES128-GCM-SHA256:"
        "ECDHE-ECDSA-AES256-GCM-SHA384:ECDHE-RSA-AES256-GCM-SHA384:"
        "ECDHE-ECDSA-CHACHA20-POLY1305:ECDHE-RSA-CHACHA20-POLY1305;\n"
        "    ssl_prefer_server_ciphers off;\n"
        "    ssl_session_cache shared:SSL:10m;\n"
        "    ssl_session_timeout 1d;\n"
        "    ssl_session_tickets off;\n"
        "\n"
        "    add_header Strict-Transport-Security \"max-age=63072000\" always;\n"
        "    add_header X-Content-Type-Options \"nosniff\" always;\n"
        "    add_header X-Frame-Options \"SAMEORIGIN\" always;\n"
        "\n"
        "    ssl_stapling on;\n"
        "    ssl_stapling_verify on;\n"
        "    resolver 8.8.8.8 8.8.4.4 valid=300s;\n"
        "    resolver_timeout 5s;\n"
        "\n"
        "    location /api/ {\n"
        "        proxy_pass http://backend:8080/;\n"
        "        proxy_set_header Host $host;\n"
        "        proxy_set_header X-Real-IP $remote_addr;\n"
        "        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;\n"
        "        proxy_set_header X-Forwarded-Proto https;\n"
        "        proxy_http_version 1.1;\n"
        "    }\n"
        "\n"
        "    location / {\n"
        "        root /usr/share/nginx/html;\n"
        "        try_files $uri $uri/ /index.html;\n"
        "\n"
        "        location ~* \\.(js|css|png|jpg|jpeg|gif|ico|svg|woff|woff2)$ {\n"
        "            expires 1y;\n"
        "            add_header Cache-Control \"public, immutable\";\n"
        "        }\n"
        "    }\n"
        "}\n"
    )
    os.makedirs("nginx", exist_ok=True)
    with open(NGINX_CONF, "w") as f:
        f.write(conf)
    print(f"  Wrote SSL {NGINX_CONF} for {domain}")


def setup_certbot_renewal_cron(domain, email):
    cron_line = "0 3 * * * certbot renew --quiet && docker compose -f /opt/polttery_farm_aryan/docker-compose.live.yml exec nginx nginx -s reload"
    result = run("crontab -l 2>/dev/null", check=False, capture=True)
    existing = result.stdout if result.returncode == 0 else ""
    if "certbot renew" in existing:
        print("  Certbot renewal cron already exists.")
        return
    new_cron = existing.rstrip("\n") + "\n" + cron_line + "\n"
    run(f'echo "{new_cron}" | crontab -', check=False)
    print("  Added certbot renewal cron (3 AM daily).")


def wait_for_postgres(retries=30, delay=2):
    print("\n[4/6] Waiting for PostgreSQL...")
    for _ in range(retries):
        result = run(
            f"docker compose -f {COMPOSE_FILE} exec -T postgres "
            f"pg_isready -U {DB_USER} -d {DB_NAME}",
            check=False, capture=True
        )
        if result.returncode == 0:
            print("  PostgreSQL ready.")
            return
        time.sleep(delay)
    print("  ERROR: PostgreSQL timeout.")
    sys.exit(1)


def load_dump():
    print(f"\n[5/6] Loading database dump...")
    result = run(
        f"docker compose -f {COMPOSE_FILE} exec -T postgres "
        f"psql -U {DB_USER} -d {DB_NAME} < {DUMP_FILE}",
        check=False
    )
    if result.returncode != 0:
        print("  WARNING: Some statements errored (OK for existing data).")
    else:
        print("  Dump loaded.")


def deploy(domain, email):
    ensure_env()

    cert_path = f"/etc/letsencrypt/live/{domain}/fullchain.pem"
    have_cert = os.path.exists(cert_path)

    if not have_cert:
        print(f"\n[1/6] Obtaining SSL certificate for {domain}...")
        install_certbot()
        obtain_cert(domain, email)
        have_cert = os.path.exists(cert_path)

    if have_cert:
        print("\n[2/6] Writing SSL nginx config...")
        setup_nginx_conf_ssl(domain)
    else:
        print("\n[2/6] WARNING: No cert — writing HTTP-only nginx config...")
        setup_nginx_conf_http_only(domain)

    print("\n[3/6] Starting containers...")
    run(f"docker compose -f {COMPOSE_FILE} up -d --build")

    wait_for_postgres()
    load_dump()

    print("\n[6/6] Verifying services...")
    run(f"docker compose -f {COMPOSE_FILE} ps")

    if have_cert:
        setup_certbot_renewal_cron(domain, email)

    proto = "https" if have_cert else "http"
    print("\n" + "=" * 55)
    print(f"  Deployment complete!")
    print(f"  URL:       {proto}://{domain}")
    if have_cert:
        print(f"  HTTP:      http://{domain} (redirects to HTTPS)")
    print()
    print("  Accounts:")
    print("    Owner:      aryan@patel.poltry")
    print("    Manager:    aryan+manager@patel.poltry")
    print("    Supervisor: aryan+supervisor@patel.poltry")
    print("    Worker:     aryan+worker@patel.poltry")
    print("    Password:   Demo12345!")
    print("=" * 55)


def teardown(delete_volumes=False):
    print("Tearing down...")
    vol_flag = "-v" if delete_volumes else ""
    run(f"docker compose -f {COMPOSE_FILE} down {vol_flag}")
    print("Done.")


def parse_args():
    args = sys.argv[1:]
    domain = None
    email = None
    action = "deploy"

    i = 0
    while i < len(args):
        if args[i] == "--domain" and i + 1 < len(args):
            domain = args[i + 1]
            i += 2
        elif args[i] == "--email" and i + 1 < len(args):
            email = args[i + 1]
            i += 2
        elif args[i] == "--down":
            action = "down"
            i += 1
        elif args[i] == "--reset":
            action = "reset"
            i += 1
        elif args[i] == "--renew":
            action = "renew"
            i += 1
        else:
            i += 1

    return action, domain, email


if __name__ == "__main__":
    action, domain, email = parse_args()

    if action == "down":
        teardown(delete_volumes=False)
    elif action == "reset":
        if not domain:
            print("ERROR: --domain required for --reset")
            sys.exit(1)
        teardown(delete_volumes=True)
        deploy(domain, email)
    elif action == "renew":
        renew_cert()
    else:
        if not domain:
            print("ERROR: --domain required")
            print("Usage: python3 deploy.py --domain patel.mepant.com")
            sys.exit(1)
        deploy(domain, email)
