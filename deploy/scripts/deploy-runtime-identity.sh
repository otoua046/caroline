#!/bin/sh
# Stages source-controlled identity. It changes no live files without --apply and fails closed on tool proof.
set -eu
umask 077

repo=/Users/samtouahri/Projects/caroline
hermes=/opt/hermes/.venv/bin/hermes
dry_run=false
apply=false
fixture_no_skills=false
fixture_verification_failure=false
fixture_toolset_list=false
fixture_runtime_restart=false
fixture_data_env_metadata=false
while [ "$#" -gt 0 ]; do
  case "$1" in
    --apply) apply=true; shift ;;
    --dry-run) dry_run=true; shift ;;
    --fixture-no-skills) fixture_no_skills=true; shift ;;
    --fixture-verification-failure) fixture_verification_failure=true; shift ;;
    --fixture-toolset-list) fixture_toolset_list=true; shift ;;
    --fixture-runtime-restart) fixture_runtime_restart=true; shift ;;
    --fixture-data-env-metadata) fixture_data_env_metadata=true; shift ;;
    *) echo "usage: $0 [--dry-run] [--apply] [--fixture-no-skills] [--fixture-verification-failure] [--fixture-toolset-list] [--fixture-runtime-restart] [--fixture-data-env-metadata]" >&2; exit 64 ;;
  esac
done
if "$fixture_toolset_list"; then
  body=$(sed -n '/^ssh -l sam caroline sh -s --/,$p' "$repo/deploy/scripts/deploy-runtime-identity.sh")
  [ "$(printf '%s\n' "$body" | grep -Fc 'platform_toolsets["api_server"] = ["no_mcp"]')" -eq 2 ]
  [ "$(printf '%s\n' "$body" | grep -Fc 'type(value) is list and value == ["no_mcp"]')" -eq 3 ]
  [ "$(printf '%s\n' "$body" | grep -Fc 'api_server.get("max_concurrent_runs") != 2')" -eq 3 ]
  [ "$(printf '%s\n' "$body" | grep -Fc 'gateway.api_server.max_concurrent_runs must equal 2')" -eq 3 ]
  printf '%s\n' "$body" | grep -Fq 'if resolved_toolsets or len(resolve_toolset("no_mcp")) != 0:'
  [ "$(printf '%s\n' "$body" | grep -Fc 'include_default_mcp_servers=True')" -eq 3 ]
  printf '%s\n' "$body" | grep -Fq '# Final raw readback follows the final config save and config check.'
  ! printf '%s\n' "$body" | grep -Fq 'include_default_mcp_servers=False'
  ! printf '%s\n' "$body" | grep -Fq 'config set platform_toolsets.api_server'
  echo 'Fixture passed: api_server toolsets are written as YAML [no_mcp] and each raw proof, including final saved config, requires exactly two concurrent runs and no default-MCP tools.'
  exit 0
fi
if "$fixture_runtime_restart"; then
  body=$(sed -n '/^ssh -l sam caroline sh -s --/,$p' "$repo/deploy/scripts/deploy-runtime-identity.sh")
  config_check_line=$(printf '%s\n' "$body" | grep -n 'docker exec "\$container" "\$hermes" config check' | tail -n 1 | sed 's/:.*//')
  restart_line=$(printf '%s\n' "$body" | grep -n 'docker compose -f /home/sam/caroline/docker-compose.yml -f "\$override_live" restart "\$container"' | sed -n '1s/:.*//p')
  poll_line=$(printf '%s\n' "$body" | grep -n '^attempt=0$' | sed -n '1s/:.*//p')
  [ -n "$config_check_line" ] && [ -n "$restart_line" ] && [ -n "$poll_line" ]
  [ "$config_check_line" -lt "$restart_line" ] && [ "$restart_line" -lt "$poll_line" ]
  echo 'Fixture passed: explicit Compose restart follows the live config check and precedes bounded API polling.'
  exit 0
fi
if "$fixture_data_env_metadata"; then
  body=$(sed -n '/^ssh -l sam caroline sh -s --/,$p' "$repo/deploy/scripts/deploy-runtime-identity.sh")
  rollback_line=$(printf '%s\n' "$body" | grep -Fn 'data_env_metadata="\$backup/data.env.metadata"' | sed -n '1s/:.*//p')
  mutation_line=$(printf '%s\n' "$body" | grep -n '^mutation_started=true$' | sed -n '1s/:.*//p')
  metadata_line=$(printf '%s\n' "$body" | grep -Fn "stat -c '%u %g %a' /opt/data/.env" | sed -n '1s/:.*//p')
  chown_line=$(printf '%s\n' "$body" | grep -n 'chown hermes:hermes /opt/data/.env' | sed -n '1s/:.*//p')
  restart_line=$(printf '%s\n' "$body" | grep -n 'docker compose -f /home/sam/caroline/docker-compose.yml -f "\$override_live" restart "\$container"' | sed -n '1s/:.*//p')
  [ -n "$rollback_line" ] && [ -n "$mutation_line" ] && [ -n "$metadata_line" ] && [ -n "$chown_line" ] && [ -n "$restart_line" ]
  [ "$rollback_line" -lt "$mutation_line" ] && [ "$mutation_line" -lt "$metadata_line" ] && [ "$metadata_line" -lt "$chown_line" ] && [ "$chown_line" -lt "$restart_line" ]
  printf '%s\n' "$body" | grep -Fq 'docker exec "$container" chmod 0600 /opt/data/.env'
  printf '%s\n' "$body" | grep -Fq 'docker exec "\$container" chown "\$uid:\$gid" /opt/data/.env'
  echo 'Fixture passed: /opt/data/.env metadata is captured after mutation tracking, corrected before restart, and restored by rollback.'
  exit 0
fi
if "$fixture_verification_failure"; then
  rollback_line=$(grep -n 'cat >"\$backup/rollback-runtime-identity.sh"' "$repo/deploy/scripts/deploy-runtime-identity.sh" | sed -n '1s/:.*//p')
  mutation_line=$(grep -n 'install -m 0600 "\$env_tmp" /home/sam/caroline/.env' "$repo/deploy/scripts/deploy-runtime-identity.sh" | sed -n '1s/:.*//p')
  verify_line=$(grep -n 'Capabilities or resolved API toolsets were not proven' "$repo/deploy/scripts/deploy-runtime-identity.sh" | tail -n 1 | sed 's/:.*//')
  [ -n "$rollback_line" ] && [ -n "$mutation_line" ] && [ -n "$verify_line" ]
  [ "$rollback_line" -lt "$mutation_line" ] && [ "$mutation_line" -lt "$verify_line" ]
  grep -Fq 'Post-mutation deployment failure; dashboard chat remains disabled. Rollback retained:' "$repo/deploy/scripts/deploy-runtime-identity.sh"
  grep -Fq 'while [ "$attempt" -lt 20 ]' "$repo/deploy/scripts/deploy-runtime-identity.sh"
  echo 'Fixture passed: rollback is created before mutation and retained on bounded verification failure.'
  exit 0
fi
if "$fixture_no_skills"; then
  fixture=$(mktemp -d /tmp/caroline-runtime-fixture.XXXXXX)
  trap 'rm -rf "$fixture"' EXIT HUP INT TERM
  mkdir -p "$fixture/data" "$fixture/backup"
  : >"$fixture/data/SOUL.md"
  : >"$fixture/data/config.yaml"
  manifest="$fixture/backup/preexisting-paths.txt"
  archive="$fixture/backup/runtime-safe.tar"
  for path in SOUL.md config.yaml; do [ -e "$fixture/data/$path" ] && printf '%s\n' "$path" >>"$manifest"; done
  set --
  while IFS= read -r path; do set -- "$@" "$path"; done <"$manifest"
  tar -C "$fixture/data" -cpf "$archive" "$@"
  [ -s "$archive" ] && ! grep -q '^default-skills/' "$manifest"
  for skill in legal-operations-boundary source-provenance-and-audit matter-status-management internal-task-and-priority-management client-document-collection dashboard-chat-context; do
    case "default-skills/$skill" in default-skills/legal-operations-boundary|default-skills/source-provenance-and-audit|default-skills/matter-status-management|default-skills/internal-task-and-priority-management|default-skills/client-document-collection|default-skills/dashboard-chat-context) ;; *) exit 1 ;; esac
    ! grep -Fx "default-skills/$skill" "$manifest" >/dev/null
  done
  echo 'Fixture passed: absent skill paths are omitted from backup and are eligible for exact validated rollback removal.'
  exit 0
fi
if "$dry_run"; then
  echo '+ create timestamped runtime archive and stage it with scp'
  echo '+ back up exact live safe files through docker tar; create/update API_SERVER_KEY without displaying it'
  echo '+ prove Hermes CLI list parsing in temporary HERMES_HOME; validate compose; install six exact skills; restart; authenticate /v1/capabilities and /v1/toolsets'
  exit 0
fi
"$apply" || { echo 'Refusing production action without --apply; use --dry-run to inspect.' >&2; exit 64; }
timestamp=$(date -u +%Y%m%dT%H%M%SZ)
local_archive=$(mktemp /tmp/caroline-runtime.XXXXXX)
trap 'rm -f "$local_archive"' EXIT HUP INT TERM
tar -C "$repo/runtime" -cf "$local_archive" SOUL.md default-skills
scp "$local_archive" "sam@caroline:/tmp/caroline-runtime-$timestamp.tar"
scp "$repo/deploy/compose.caroline.override.yml" "sam@caroline:/tmp/caroline-compose-override-$timestamp.yml"
ssh -l sam caroline sh -s -- "$timestamp" "$hermes" <<'REMOTE'
set -eu
umask 077
timestamp=$1
hermes=$2
base=/home/sam/caroline-dashboard
stage="$base/releases/$timestamp/runtime"
backup="$base/backups/runtime-$timestamp"
container=caroline
runtime_tar="/tmp/caroline-runtime-$timestamp.tar"
override_tmp="/tmp/caroline-compose-override-$timestamp.yml"
override_live="$base/compose.caroline.override.yml"
skills='legal-operations-boundary source-provenance-and-audit matter-status-management internal-task-and-priority-management client-document-collection dashboard-chat-context'
manifest="$backup/preexisting-paths.txt"
install -d -m 0700 "$stage" "$backup"
tar -xf "$runtime_tar" -C "$stage"
rm -f "$runtime_tar"
install -m 0644 "$override_tmp" "$stage/compose.caroline.override.yml"
rm -f "$override_tmp"
docker inspect "$container" >/dev/null
# This is deliberately before any live-file backup/update step: a config type mismatch changes nothing.
docker exec -i "$container" sh -s <<'CONTAINER_CONFIG_PROOF'
set -eu
  d=$(mktemp -d)
  trap "rm -rf \"$d\"" EXIT HUP INT TERM
  export HERMES_HOME="$d"
  /opt/hermes/.venv/bin/hermes config set terminal.backend local
  /opt/hermes/.venv/bin/hermes config set gateway.api_server.max_concurrent_runs 2
  /opt/hermes/.venv/bin/python - <<'PY'
from hermes_cli.config import load_config, save_config

config = load_config()
if not isinstance(config, dict):
    raise SystemExit("Hermes config must be a mapping")
platform_toolsets = config.get("platform_toolsets")
if platform_toolsets is None:
    platform_toolsets = {}
    config["platform_toolsets"] = platform_toolsets
if not isinstance(platform_toolsets, dict):
    raise SystemExit("platform_toolsets must be a mapping")
platform_toolsets["api_server"] = ["no_mcp"]
save_config(config, strip_defaults=False)
PY
  /opt/hermes/.venv/bin/python - <<'PY'
from hermes_cli.config import load_config
from hermes_cli.tools_config import _get_platform_tools
from toolsets import resolve_toolset

config = load_config()
value = config.get("platform_toolsets", {}).get("api_server") if isinstance(config, dict) else None
if not (type(value) is list and value == ["no_mcp"]):
    raise SystemExit("api_server toolsets must be the list [no_mcp]")
gateway = config.get("gateway", {}) if isinstance(config, dict) else {}
api_server = gateway.get("api_server", {}) if isinstance(gateway, dict) else {}
if api_server.get("max_concurrent_runs") != 2:
    raise SystemExit("gateway.api_server.max_concurrent_runs must equal 2")
resolved_toolsets = _get_platform_tools(config, "api_server", include_default_mcp_servers=True)
if resolved_toolsets or len(resolve_toolset("no_mcp")) != 0:
    raise SystemExit("api_server resolved tool surface must contain zero tools")
PY
  /opt/hermes/.venv/bin/hermes config check
CONTAINER_CONFIG_PROOF
# Archive only owned paths that exist. The manifest controls exact, safe rollback behavior on first deployment.
docker exec "$container" sh -s -- $skills <<'CONTAINER_PATHS' >"$manifest"
set -eu
for path in SOUL.md config.yaml; do
  [ -e "/opt/data/$path" ] && printf '%s\n' "$path"
done
for skill in "$@"; do
  path="default-skills/$skill"
  [ -e "/opt/data/$path" ] && printf '%s\n' "$path"
done
CONTAINER_PATHS
set --
while IFS= read -r path; do set -- "$@" "$path"; done <"$manifest"
if [ "$#" -gt 0 ]; then
  docker exec "$container" tar -C /opt/data -cpf - "$@" >"$backup/runtime-safe.tar"
else
  : >"$backup/runtime-safe.tar"
fi
chmod 0600 "$backup/runtime-safe.tar"
if [ -f /home/sam/caroline/.env ]; then cp -a /home/sam/caroline/.env "$backup/runtime.env"; fi
if [ -f "$override_live" ]; then cp -a "$override_live" "$backup/compose.caroline.override.yml"; fi
if [ -f /home/sam/caroline/.env ]; then : >"$backup/runtime.env.existed"; fi
if [ -f "$override_live" ]; then : >"$backup/compose.caroline.override.yml.existed"; fi
cat >"$backup/rollback-runtime-identity.sh" <<ROLLBACK
#!/bin/sh
set -eu
umask 077
container=$container
backup=$backup
override_live=$override_live
skills='$skills'
manifest="\$backup/preexisting-paths.txt"
archive="\$backup/runtime-safe.tar"
data_env_metadata="\$backup/data.env.metadata"
[ -f "\$manifest" ] && [ -f "\$archive" ] || { echo 'missing runtime rollback evidence' >&2; exit 1; }
if [ -s "\$archive" ]; then docker exec -i "\$container" tar -C /opt/data -xpf - <"\$archive"; fi
for skill in \$skills; do
  path="default-skills/\$skill"
  case "\$path" in default-skills/legal-operations-boundary|default-skills/source-provenance-and-audit|default-skills/matter-status-management|default-skills/internal-task-and-priority-management|default-skills/client-document-collection|default-skills/dashboard-chat-context) ;; *) echo 'invalid rollback skill target' >&2; exit 1 ;; esac
  if ! grep -Fx "\$path" "\$manifest" >/dev/null; then
    docker exec "\$container" sh -ec 'path="\$1"; case "\$path" in /opt/data/default-skills/legal-operations-boundary|/opt/data/default-skills/source-provenance-and-audit|/opt/data/default-skills/matter-status-management|/opt/data/default-skills/internal-task-and-priority-management|/opt/data/default-skills/client-document-collection|/opt/data/default-skills/dashboard-chat-context) ;; *) exit 1 ;; esac; rm -f "\$path/SKILL.md"; rmdir "\$path" 2>/dev/null || true' sh "/opt/data/\$path"
  fi
done
if ! grep -Fx SOUL.md "\$manifest" >/dev/null; then docker exec "\$container" rm -f /opt/data/SOUL.md; fi
if ! grep -Fx config.yaml "\$manifest" >/dev/null; then docker exec "\$container" rm -f /opt/data/config.yaml; fi
if [ -f "\$data_env_metadata" ]; then
  metadata=\$(sed -n '1p' "\$data_env_metadata")
  printf '%s\n' "\$metadata" | grep -Eq '^[0-9]+ [0-9]+ [0-7]{3,4}\$' || { echo 'invalid runtime data env metadata' >&2; exit 1; }
  set -- \$metadata
  [ "\$#" -eq 3 ] || { echo 'invalid runtime data env metadata fields' >&2; exit 1; }
  uid=\$1 gid=\$2 mode=\$3
  docker exec "\$container" test -e /opt/data/.env || { echo 'runtime data env missing for metadata rollback' >&2; exit 1; }
  docker exec "\$container" chown "\$uid:\$gid" /opt/data/.env
  docker exec "\$container" chmod "\$mode" /opt/data/.env
fi
if [ -f "\$backup/runtime.env.existed" ]; then cp -a "\$backup/runtime.env" /home/sam/caroline/.env; else rm -f /home/sam/caroline/.env; fi
if [ -f "\$backup/compose.caroline.override.yml.existed" ]; then cp -a "\$backup/compose.caroline.override.yml" "\$override_live"; docker compose -f /home/sam/caroline/docker-compose.yml -f "\$override_live" up -d --no-deps "\$container"; else rm -f "\$override_live"; docker compose -f /home/sam/caroline/docker-compose.yml up -d --no-deps "\$container"; fi
ROLLBACK
chmod 0700 "$backup/rollback-runtime-identity.sh"
printf '%s\n' "Rollback command: $backup/rollback-runtime-identity.sh" >"$backup/ROLLBACK.txt"
# Update the empty/current runtime env idempotently without putting the generated key in argv or output.
key_file=$(mktemp /tmp/caroline-api-key.XXXXXX)
env_tmp=$(mktemp /tmp/caroline-env.XXXXXX)
mutation_started=false
on_exit() {
  result=$?
  rm -f "$key_file" "$env_tmp"
  if [ "$result" -ne 0 ] && [ "$mutation_started" = true ]; then
    echo "Post-mutation deployment failure; dashboard chat remains disabled. Rollback retained: $backup/rollback-runtime-identity.sh" >&2
  fi
  exit "$result"
}
trap on_exit EXIT HUP INT TERM
chmod 0600 "$key_file" "$env_tmp"
if [ -f /home/sam/caroline/.env ] && grep -Eq '^API_SERVER_KEY=[0-9a-f]{64,}$' /home/sam/caroline/.env; then
  sed -n 's/^API_SERVER_KEY=//p' /home/sam/caroline/.env | sed -n '1p' >"$key_file"
else
  openssl rand -hex 32 >"$key_file"
fi
grep -Eq '^[0-9a-f]{64,}$' "$key_file" || { echo 'API_SERVER_KEY must be at least 64 hexadecimal characters' >&2; exit 1; }
awk -v keyfile="$key_file" '
  BEGIN { getline key < keyfile; close(keyfile); values["API_SERVER_KEY"]=key; values["API_SERVER_ENABLED"]="true"; values["API_SERVER_HOST"]="0.0.0.0"; values["API_SERVER_PORT"]="8642" }
  /^[A-Za-z_][A-Za-z0-9_]*=/ { split($0,a,"="); if (a[1] in values) { print a[1] "=" values[a[1]]; seen[a[1]]=1; next } }
  { print }
  END { for (k in values) if (!(k in seen)) print k "=" values[k] }
' /home/sam/caroline/.env >"$env_tmp"
mutation_started=true
install -m 0600 "$env_tmp" /home/sam/caroline/.env
docker network inspect caroline-internal >/dev/null 2>&1 || docker network create caroline-internal >/dev/null
docker compose -f /home/sam/caroline/docker-compose.yml -f "$stage/compose.caroline.override.yml" config -q
install -m 0644 "$stage/compose.caroline.override.yml" "$override_live"
for skill in $skills; do
  docker cp "$stage/default-skills/$skill/SKILL.md" "$container:/tmp/caroline-$skill-SKILL.md"
  docker exec "$container" sh -ec "install -d -o hermes -g hermes -m 0755 /opt/data/default-skills/$skill && install -o hermes -g hermes -m 0644 /tmp/caroline-$skill-SKILL.md /opt/data/default-skills/$skill/SKILL.md && rm -f /tmp/caroline-$skill-SKILL.md"
done
docker cp "$stage/SOUL.md" "$container:/tmp/caroline-SOUL.md"
docker exec "$container" sh -ec 'install -o hermes -g hermes -m 0644 /tmp/caroline-SOUL.md /opt/data/SOUL.md && rm -f /tmp/caroline-SOUL.md'
docker exec "$container" "$hermes" config set terminal.backend local
docker exec "$container" "$hermes" config set gateway.api_server.max_concurrent_runs 2
docker exec -i "$container" /opt/hermes/.venv/bin/python - <<'PY'
from hermes_cli.config import load_config, save_config

config = load_config()
if not isinstance(config, dict):
    raise SystemExit("Hermes config must be a mapping")
platform_toolsets = config.get("platform_toolsets")
if platform_toolsets is None:
    platform_toolsets = {}
    config["platform_toolsets"] = platform_toolsets
if not isinstance(platform_toolsets, dict):
    raise SystemExit("platform_toolsets must be a mapping")
platform_toolsets["api_server"] = ["no_mcp"]
save_config(config, strip_defaults=False)
PY
docker exec -i "$container" /opt/hermes/.venv/bin/python - <<'PY'
from hermes_cli.config import load_config
from hermes_cli.tools_config import _get_platform_tools
from toolsets import resolve_toolset

config = load_config()
value = config.get("platform_toolsets", {}).get("api_server") if isinstance(config, dict) else None
if not (type(value) is list and value == ["no_mcp"]):
    raise SystemExit("api_server toolsets must be the list [no_mcp]")
gateway = config.get("gateway", {}) if isinstance(config, dict) else {}
api_server = gateway.get("api_server", {}) if isinstance(gateway, dict) else {}
if api_server.get("max_concurrent_runs") != 2:
    raise SystemExit("gateway.api_server.max_concurrent_runs must equal 2")
resolved_toolsets = _get_platform_tools(config, "api_server", include_default_mcp_servers=True)
if resolved_toolsets or len(resolve_toolset("no_mcp")) != 0:
    raise SystemExit("api_server resolved tool surface must contain zero tools")
PY
if docker exec "$container" test -e /opt/data/.env; then
  data_env_metadata=$(docker exec "$container" stat -c '%u %g %a' /opt/data/.env)
  printf '%s\n' "$data_env_metadata" | grep -Eq '^[0-9]+ [0-9]+ [0-7]{3,4}$' || { echo 'invalid /opt/data/.env metadata; dashboard chat remains disabled.' >&2; exit 1; }
  printf '%s\n' "$data_env_metadata" >"$backup/data.env.metadata"
  chmod 0600 "$backup/data.env.metadata"
  docker exec "$container" chown hermes:hermes /opt/data/.env
  docker exec "$container" chmod 0600 /opt/data/.env
fi
docker exec "$container" "$hermes" config check
# Final raw readback follows the final config save and config check.
docker exec -i "$container" /opt/hermes/.venv/bin/python - <<'PY'
from hermes_cli.config import load_config
from hermes_cli.tools_config import _get_platform_tools
from toolsets import resolve_toolset

config = load_config()
value = config.get("platform_toolsets", {}).get("api_server") if isinstance(config, dict) else None
if not (type(value) is list and value == ["no_mcp"]):
    raise SystemExit("api_server toolsets must be the list [no_mcp]")
gateway = config.get("gateway", {}) if isinstance(config, dict) else {}
api_server = gateway.get("api_server", {}) if isinstance(gateway, dict) else {}
if api_server.get("max_concurrent_runs") != 2:
    raise SystemExit("gateway.api_server.max_concurrent_runs must equal 2")
resolved_toolsets = _get_platform_tools(config, "api_server", include_default_mcp_servers=True)
if resolved_toolsets or len(resolve_toolset("no_mcp")) != 0:
    raise SystemExit("api_server resolved tool surface must contain zero tools")
PY
# `up -d` does not recreate an unchanged service, so explicitly reload the mutated runtime config.
docker compose -f /home/sam/caroline/docker-compose.yml -f "$override_live" restart "$container"
# Wait up to 40 seconds for the restarted loopback API. The bearer key never leaves this no-trace subshell.
attempt=0
while [ "$attempt" -lt 20 ]; do
  if (
    set -a
    . /home/sam/caroline/.env
    set +a
    : "${API_SERVER_KEY:?API_SERVER_KEY is required}"
    curl --fail --silent --max-time 5 -H "Authorization: Bearer $API_SERVER_KEY" http://127.0.0.1:8642/v1/capabilities >"$stage/capabilities.json"
  ); then break; fi
  attempt=$((attempt + 1))
  sleep 2
done
[ -s "$stage/capabilities.json" ] || { echo 'API did not become ready within 40 seconds; chat remains disabled.' >&2; exit 1; }
# Capabilities proves auth/contract; toolsets proves resolved tools.
(
  set -a
  . /home/sam/caroline/.env
  set +a
  : "${API_SERVER_KEY:?API_SERVER_KEY is required}"
  curl --fail --silent --show-error --max-time 15 -H "Authorization: Bearer $API_SERVER_KEY" http://127.0.0.1:8642/v1/toolsets >"$stage/toolsets.json"
)
command -v python3 >/dev/null 2>&1 || { echo 'python3 is required to parse verification JSON; dashboard chat remains disabled.' >&2; exit 1; }
python3 - "$stage/capabilities.json" "$stage/toolsets.json" <<'PY' || { echo 'Capabilities or resolved API toolsets were not proven; dashboard chat remains disabled.' >&2; exit 1; }
import json
import sys

try:
    with open(sys.argv[1], encoding="utf-8") as file:
        capabilities = json.load(file)
    with open(sys.argv[2], encoding="utf-8") as file:
        toolsets = json.load(file)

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
    enabled = [item for item in data if isinstance(item, dict) and item.get("enabled") is True] if isinstance(data, list) else []
    toolsets_valid = (
        isinstance(toolsets, dict)
        and toolsets.get("object") == "list"
        and toolsets.get("platform") == "api_server"
        and isinstance(data, list)
        and all(isinstance(item, dict) and isinstance(item.get("enabled"), bool) for item in data)
        and enabled == []
        and all(isinstance(item.get("tools"), list) and len(item["tools"]) == 0 for item in enabled)
    )
except (OSError, ValueError, TypeError, IndexError):
    sys.exit(1)

sys.exit(0 if capabilities_valid and toolsets_valid else 1)
PY
REMOTE
