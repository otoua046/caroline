#!/bin/sh
# Run as sam on the VPS after a runtime release. It prints only endpoint status, never the bearer value or response bodies.
set -eu
umask 077

dry_run=false
[ "${1:-}" = --dry-run ] && dry_run=true
if "$dry_run"; then
  echo '+ authenticate GET /v1/capabilities, GET /v1/toolsets, and GET /health/detailed using /home/sam/caroline/.env'
  echo '+ fail unless the API contract is present and every enabled resolved toolset has zero tools (only no_mcp enabled)'
  exit 0
fi
command -v jq >/dev/null 2>&1 || { echo 'jq is required for fail-closed verification' >&2; exit 1; }
tmp_dir=$(mktemp -d /tmp/caroline-api-verify.XXXXXX)
trap 'rm -rf "$tmp_dir"' EXIT HUP INT TERM
(
  set -a
  . /home/sam/caroline/.env
  set +a
  : "${API_SERVER_KEY:?API_SERVER_KEY is required}"
  curl --fail --silent --show-error --max-time 15 -H "Authorization: Bearer $API_SERVER_KEY" http://127.0.0.1:8642/v1/capabilities >"$tmp_dir/capabilities.json"
  curl --fail --silent --show-error --max-time 15 -H "Authorization: Bearer $API_SERVER_KEY" http://127.0.0.1:8642/v1/toolsets >"$tmp_dir/toolsets.json"
  curl --fail --silent --show-error --max-time 15 -H "Authorization: Bearer $API_SERVER_KEY" http://127.0.0.1:8642/health/detailed >"$tmp_dir/health-detailed.json"
)
jq -e '.object == "hermes.api_server.capabilities" and .auth.required == true and .endpoints.toolsets.path == "/v1/toolsets"' "$tmp_dir/capabilities.json" >/dev/null
jq -e '.object == "list" and .platform == "api_server" and ([.data[] | select(.enabled) | .tools | length] | all(. == 0)) and ([.data[] | select(.enabled) | .name] == ["no_mcp"])' "$tmp_dir/toolsets.json" >/dev/null
jq -e 'has("readiness") and has("gateway_state") and has("platforms") and has("active_agents") and has("gateway_busy") and has("gateway_drainable") and has("updated_at") and has("pid")' "$tmp_dir/health-detailed.json" >/dev/null
echo 'Runtime API verification passed: authenticated contract, zero resolved enabled tools, and detailed health shape.'
