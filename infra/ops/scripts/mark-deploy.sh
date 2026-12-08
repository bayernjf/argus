#!/usr/bin/env bash
# Mark a deployment on the Tier0 dashboard via the Grafana annotations API.
# Usage: ./scripts/mark-deploy.sh <service> <version> [text]
set -euo pipefail
service="${1:?usage: mark-deploy.sh <service> <version> [text]}"
version="${2:?usage: mark-deploy.sh <service> <version> [text]}"
text="${3:-deployed $service $version}"
grafana="${GRAFANA_URL:-http://127.0.0.1:8711}"
user="${GRAFANA_ADMIN_USER:-admin}"
pass="${GRAFANA_ADMIN_PASSWORD:-admin}"
curl -fsS -u "$user:$pass" -H 'content-type: application/json' \
  -X POST "$grafana/api/annotations" \
  -d "$(python3 - "$service" "$version" "$text" <<'PY'
import json, sys, time
service, version, text = sys.argv[1:4]
print(json.dumps({
    "dashboardUID": "tier0-overview",
    "time": int(time.time() * 1000),
    "tags": ["deploy", service, version],
    "text": text,
}))
PY
)" >/dev/null
echo "annotated $service $version at $grafana"
