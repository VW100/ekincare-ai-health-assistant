#!/usr/bin/env bash
# Smoke test for the API. Requires the backend to be running on :3000.
set -e
H='X-User-Email: vaibhav@ekincare.com'
B='http://localhost:3000'

echo "== /health =="
curl -sf "$B/api/v1/health" | head -c 200; echo

echo "== /reports =="
curl -sf -H "$H" "$B/api/v1/reports" | head -c 400; echo

ID=$(curl -sf -H "$H" "$B/api/v1/reports" | grep -oE '"id":[0-9]+' | head -1 | grep -oE '[0-9]+')
echo "first report id: $ID"

echo "== /reports/:id =="
curl -sf -H "$H" "$B/api/v1/reports/$ID" | head -c 400; echo

echo "== POST /reports/:id/analyze =="
curl -sf -H "$H" -X POST "$B/api/v1/reports/$ID/analyze" | head -c 600; echo

echo "== POST /reports/:id/chat =="
curl -sf -H "$H" -X POST -H 'Content-Type: application/json' \
  -d '{"history":[],"user_message":"My breakfast is usually cereal and coffee."}' \
  "$B/api/v1/reports/$ID/chat" | head -c 400; echo

echo "OK"
