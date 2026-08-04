#!/bin/sh
# Run as sam on the VPS after a runtime release. It prints only endpoint status, never the bearer value or response bodies.
set -eu
umask 077

dry_run=false
fixture_json=false
case "${1:-}" in
  --dry-run) dry_run=true ;;
  --fixture-json) fixture_json=true ;;
  '') ;;
  *) echo "usage: $0 [--dry-run|--fixture-json]" >&2; exit 64 ;;
esac

verify_api_json() {
  command -v python3 >/dev/null 2>&1 || { echo 'python3 is required for fail-closed verification' >&2; return 1; }
  python3 - "$1" "$2" "$3" <<'PY'
import json
import sys

try:
    with open(sys.argv[1], encoding="utf-8") as file:
        capabilities = json.load(file)
    with open(sys.argv[2], encoding="utf-8") as file:
        toolsets = json.load(file)
    with open(sys.argv[3], encoding="utf-8") as file:
        health = json.load(file)

    capabilities_valid = (
        isinstance(capabilities, dict)
        and capabilities.get("object") == "hermes.api_server.capabilities"
        and isinstance(capabilities.get("auth"), dict)
        and capabilities["auth"].get("required") is True
        and isinstance(capabilities.get("runtime"), dict)
        and capabilities["runtime"].get("tool_execution") == "server"
        and isinstance(capabilities.get("endpoints"), dict)
        and isinstance(capabilities["endpoints"].get("toolsets"), dict)
        and capabilities["endpoints"]["toolsets"].get("path") == "/v1/toolsets"
    )
    data = toolsets.get("data") if isinstance(toolsets, dict) else None
    catalog_valid = (
        isinstance(toolsets, dict)
        and toolsets.get("object") == "list"
        and toolsets.get("platform") == "api_server"
        and isinstance(data, list)
        and len(data) > 0
        and all(
            isinstance(item, dict)
            and isinstance(item.get("name"), str)
            and bool(item["name"])
            and isinstance(item.get("enabled"), bool)
            and isinstance(item.get("tools"), list)
            for item in data
        )
        and not any(item["enabled"] for item in data)
    )
    health_valid = (
        isinstance(health, dict)
        and all(key in health for key in (
            "readiness", "gateway_state", "platforms", "active_agents",
            "gateway_busy", "gateway_drainable", "updated_at", "pid",
        ))
    )
except (OSError, ValueError, TypeError, IndexError):
    sys.exit(1)

sys.exit(0 if capabilities_valid and catalog_valid and health_valid else 1)
PY
}

verify_raw_toolset_sentinel_with_python() {
  "$@" - <<'PY'
from hermes_cli.config import load_config
from hermes_cli.tools_config import _get_platform_tools

config = load_config()
value = config.get("platform_toolsets", {}).get("api_server") if isinstance(config, dict) else None
if not (type(value) is list and value == ["no_mcp"]):
    raise SystemExit("api_server toolsets must be the list [no_mcp]")
gateway = config.get("gateway", {}) if isinstance(config, dict) else {}
api_server = gateway.get("api_server", {}) if isinstance(gateway, dict) else {}
if api_server.get("max_concurrent_runs") != 2:
    raise SystemExit("gateway.api_server.max_concurrent_runs must equal 2")
if _get_platform_tools(config, "api_server", include_default_mcp_servers=True):
    raise SystemExit("api_server toolsets must resolve to an empty surface")
PY
}

verify_raw_toolset_sentinel() {
  verify_raw_toolset_sentinel_with_python docker exec -i caroline /opt/hermes/.venv/bin/python
}

if "$fixture_json"; then
  fixture=$(mktemp -d /tmp/caroline-api-verify-fixture.XXXXXX)
  trap 'rm -rf "$fixture"' EXIT HUP INT TERM
  printf '%s\n' '{"object":"hermes.api_server.capabilities","auth":{"required":true},"runtime":{"tool_execution":"server"},"endpoints":{"toolsets":{"path":"/v1/toolsets"}}}' >"$fixture/capabilities.json"
  printf '%s\n' '{"object":"list","platform":"api_server","data":[{"name":"native","enabled":false,"tools":["tool"]}]}' >"$fixture/toolsets-valid.json"
  printf '%s\n' '{"object":"list","platform":"api_server","data":[{"name":"native","enabled":true,"tools":[]}]}' >"$fixture/toolsets-invalid.json"
  printf '%s\n' '{"readiness":{},"gateway_state":"ready","platforms":[],"active_agents":0,"gateway_busy":false,"gateway_drainable":true,"updated_at":"now","pid":1}' >"$fixture/health.json"
  verify_api_json "$fixture/capabilities.json" "$fixture/toolsets-valid.json" "$fixture/health.json"
  if verify_api_json "$fixture/capabilities.json" "$fixture/toolsets-invalid.json" "$fixture/health.json"; then
    echo 'Fixture failed: an enabled toolset was accepted.' >&2
    exit 1
  fi
  mkdir -p "$fixture/stubs/hermes_cli"
  printf '%s\n' 'from .config import load_config' >"$fixture/stubs/hermes_cli/__init__.py"
  cat >"$fixture/stubs/hermes_cli/config.py" <<'PY'
import json
import os

def load_config():
    with open(os.environ["CAROLINE_TEST_CONFIG_PATH"], encoding="utf-8") as file:
        return json.load(file)
PY
  cat >"$fixture/stubs/hermes_cli/tools_config.py" <<'PY'
def _get_platform_tools(config, platform, include_default_mcp_servers=False):
    if platform != "api_server" or include_default_mcp_servers is not True:
        raise RuntimeError("fixture did not request the complete default-MCP surface")
    value = config.get("platform_toolsets", {}).get(platform)
    return [] if value == ["no_mcp"] else ["default-mcp"]
PY
  cat >"$fixture/stubs/toolsets.py" <<'PY'
def resolve_toolset(name):
    return [] if name == "no_mcp" else [name]
PY
  printf '%s\n' '{"platform_toolsets":{"api_server":["no_mcp"]},"gateway":{"api_server":{"max_concurrent_runs":2}}}' >"$fixture/config-valid.json"
  printf '%s\n' '{"platform_toolsets":{"api_server":["no_mcp"]},"gateway":{"api_server":{"max_concurrent_runs":1}}}' >"$fixture/config-invalid-concurrency.json"
  CAROLINE_TEST_CONFIG_PATH="$fixture/config-valid.json" PYTHONPATH="$fixture/stubs" verify_raw_toolset_sentinel_with_python python3
  if CAROLINE_TEST_CONFIG_PATH="$fixture/config-invalid-concurrency.json" PYTHONPATH="$fixture/stubs" verify_raw_toolset_sentinel_with_python python3; then
    echo 'Fixture failed: a max_concurrent_runs value other than two was accepted.' >&2
    exit 1
  fi
  echo 'Fixture passed: nonempty disabled catalog accepted, enabled entry rejected, and raw sentinel/config proof rejects any concurrency value other than two while resolving default MCP servers.'
  exit 0
fi
if "$dry_run"; then
  echo '+ authenticate GET /v1/capabilities, GET /v1/toolsets, and GET /health/detailed using /home/sam/caroline/.env'
  echo '+ prove raw platform_toolsets.api_server is [no_mcp], gateway.api_server.max_concurrent_runs is 2, and resolution is empty with default MCP servers included'
  echo '+ fail unless the API contract is present and the nonempty toolset catalog has zero enabled entries'
  exit 0
fi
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
verify_raw_toolset_sentinel
verify_api_json "$tmp_dir/capabilities.json" "$tmp_dir/toolsets.json" "$tmp_dir/health-detailed.json" || { echo 'Runtime API contract or zero enabled toolset surface was not proven.' >&2; exit 1; }
echo 'Runtime API verification passed: raw [no_mcp] sentinel, max_concurrent_runs=2, zero enabled catalog entries, authenticated contract, and detailed health shape.'
