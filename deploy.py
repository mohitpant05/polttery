#!/usr/bin/env python3
"""
Patel Poultry Farm — Live Deployment Script

Usage:
    python3 deploy.py          # Full deploy: up containers, load dump
    python3 deploy.py --down   # Tear down everything (keeps volumes)
    python3 deploy.py --reset  # Tear down + delete volumes, then redeploy fresh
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


def ensure_env():
    if not os.path.exists(ENV_FILE):
        if os.path.exists(ENV_TEMPLATE):
            shutil.copy(ENV_TEMPLATE, ENV_FILE)
            print(f"  Created {ENV_FILE} from {ENV_TEMPLATE}")
        else:
            print(f"  ERROR: Neither {ENV_FILE} nor {ENV_TEMPLATE} found.")
            sys.exit(1)


def run(cmd, check=True, capture=False):
    print(f"  > {cmd}")
    result = subprocess.run(
        cmd, shell=True, check=check,
        capture_output=capture, text=True
    )
    return result


def wait_for_postgres(retries=30, delay=2):
    print("\n[2/4] Waiting for PostgreSQL to be ready...")
    for i in range(retries):
        result = run(
            f"docker compose -f {COMPOSE_FILE} exec -T postgres "
            f"pg_isready -U {DB_USER} -d {DB_NAME}",
            check=False, capture=True
        )
        if result.returncode == 0:
            print("  PostgreSQL is ready.")
            return
        time.sleep(delay)
    print("  ERROR: PostgreSQL did not become ready in time.")
    sys.exit(1)


def load_dump():
    print(f"\n[3/4] Loading database dump from {DUMP_FILE}...")
    result = run(
        f"docker compose -f {COMPOSE_FILE} exec -T postgres "
        f"psql -U {DB_USER} -d {DB_NAME} < {DUMP_FILE}",
        check=False
    )
    if result.returncode != 0:
        print("  WARNING: Some dump statements may have errored (OK for clean db).")
    else:
        print("  Dump loaded successfully.")


def deploy():
    ensure_env()
    print("[1/4] Starting containers...")
    run(f"docker compose -f {COMPOSE_FILE} up -d --build")

    wait_for_postgres()
    load_dump()

    print("\n[4/4] Verifying services...")
    run(f"docker compose -f {COMPOSE_FILE} ps")

    print("\n" + "=" * 50)
    print("  Deployment complete!")
    print("  Frontend:  http://localhost (port 80)")
    print("  Backend:   http://localhost:8080")
    print("  Database:  localhost:5432")
    print("")
    print("  Accounts:")
    print("    Owner:      aryan@patel.poltry")
    print("    Manager:    aryan+manager@patel.poltry")
    print("    Supervisor: aryan+supervisor@patel.poltry")
    print("    Worker:     aryan+worker@patel.poltry")
    print("    Password:   Demo12345!")
    print("=" * 50)


def teardown(delete_volumes=False):
    print("Tearing down containers...")
    vol_flag = "-v" if delete_volumes else ""
    run(f"docker compose -f {COMPOSE_FILE} down {vol_flag}")
    print("Done.")


if __name__ == "__main__":
    args = sys.argv[1:]

    if "--down" in args:
        teardown(delete_volumes=False)
    elif "--reset" in args:
        teardown(delete_volumes=True)
        deploy()
    else:
        deploy()
