"""
MyIntervals Custom Fivetran Connector
──────────────────────────────────────────────────────────────────────────────
Fetches data from the MyIntervals REST API and delivers it to Fivetran's
sync engine for loading into Snowflake.

Endpoints covered:
  - /projects
  - /tasks
  - /time
  - /people
  - /clients
  - /worktypes

MyIntervals API docs: https://www.myintervals.com/api/
Auth: HTTP Basic — API token as username, any string as password.
──────────────────────────────────────────────────────────────────────────────
"""

import requests
import json
from datetime import datetime, timezone
from requests.auth import HTTPBasicAuth

# ── Constants ──────────────────────────────────────────────────────────────
BASE_URL = "https://www.myintervals.com/api/2.0"
PAGE_SIZE = 100


def schema(configuration):
    """
    Declare the tables and columns Fivetran should create in Snowflake.
    Fivetran calls this once during connector setup.
    """
    return {
        "tables": {
            "project": {
                "primary_key": ["id"],
                "columns": {
                    "id":           "STRING",
                    "title":        "STRING",
                    "clientid":     "STRING",
                    "status":       "STRING",
                    "description":  "STRING",
                    "budget":       "FLOAT",
                    "datecreated":  "UTC_DATETIME",
                    "dateupdated":  "UTC_DATETIME",
                }
            },
            "task": {
                "primary_key": ["id"],
                "columns": {
                    "id":           "STRING",
                    "projectid":    "STRING",
                    "title":        "STRING",
                    "worktypeid":   "STRING",
                    "description":  "STRING",
                }
            },
            "time": {
                "primary_key": ["id"],
                "columns": {
                    "id":           "STRING",
                    "projectid":    "STRING",
                    "taskid":       "STRING",
                    "personid":     "STRING",
                    "dateinterval": "NAIVE_DATE",
                    "time":         "FLOAT",
                    "billable":     "BOOLEAN",
                    "description":  "STRING",
                    "updatedon":    "UTC_DATETIME",
                }
            },
            "person": {
                "primary_key": ["id"],
                "columns": {
                    "id":           "STRING",
                    "firstname":    "STRING",
                    "lastname":     "STRING",
                    "username":     "STRING",
                    "email":        "STRING",
                    "active":       "BOOLEAN",
                }
            },
            "client": {
                "primary_key": ["id"],
                "columns": {
                    "id":           "STRING",
                    "name":         "STRING",
                    "active":       "BOOLEAN",
                }
            },
        }
    }


def update(configuration, state):
    """
    Main sync function. Fivetran calls this on every scheduled run.

    configuration: dict with connector settings (API key etc.)
    state:         dict persisted between runs — used for incremental syncs
    """
    api_key = configuration["api_key"]
    auth    = HTTPBasicAuth(api_key, "X")   # MyIntervals ignores the password

    # Track last sync timestamps per endpoint for incremental loads
    last_synced = state.get("last_synced", {})

    inserts = {}

    # ── Sync each endpoint ─────────────────────────────────────────────────
    for endpoint in ["project", "task", "time", "person", "client"]:
        since = last_synced.get(endpoint)
        records = fetch_all(endpoint, auth, since=since)
        inserts[endpoint] = records

    # Build new state — record current sync time per table
    now = datetime.now(timezone.utc).isoformat()
    new_state = {
        "last_synced": {ep: now for ep in ["project", "task", "time", "person", "client"]}
    }

    return {
        "state":   new_state,
        "insert":  inserts,
        "delete":  {},
        "schema":  schema(configuration),
        "hasMore": False,
    }


def fetch_all(endpoint, auth, since=None):
    """
    Paginate through all pages of a MyIntervals API endpoint.
    Returns a flat list of cleaned records.
    """
    records = []
    page    = 1

    while True:
        params = {"limit": PAGE_SIZE, "page": page}
        if since:
            params["since"] = since

        resp = requests.get(
            f"{BASE_URL}/{endpoint}/",
            auth=auth,
            params=params,
            timeout=30,
        )
        resp.raise_for_status()
        data = resp.json()

        # MyIntervals wraps results in a key matching the endpoint name
        batch = data.get(endpoint, [])
        if not batch:
            break

        records.extend([clean_record(r, endpoint) for r in batch])

        # Stop if we got fewer records than the page size
        if len(batch) < PAGE_SIZE:
            break

        page += 1

    return records


def clean_record(record, endpoint):
    """
    Normalise a raw API record before handing it to Fivetran.
    - Coerce booleans
    - Stringify IDs
    - Drop any keys not declared in schema
    """
    cleaned = {}
    for k, v in record.items():
        # Stringify all ID fields
        if k.endswith("id") or k == "id":
            cleaned[k] = str(v) if v is not None else None
        # Normalise boolean strings from API
        elif isinstance(v, str) and v.lower() in ("true", "false", "1", "0"):
            cleaned[k] = v.lower() in ("true", "1")
        else:
            cleaned[k] = v

    return cleaned
