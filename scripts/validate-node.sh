#!/usr/bin/env bash
# Validate a node handoff: stdio MCP handshake, tool discovery and one
# receipted tool call against the target's gateway over ssh.
# Usage: scripts/validate-node.sh [config/handoff.env]
set -euo pipefail

cfg="${1:-config/handoff.env}"
if [[ -f "$cfg" ]]; then
  # shellcheck disable=SC1090
  source "$cfg"
fi

: "${NODE_ID:?set NODE_ID (see config/handoff.env.example)}"
: "${NODE_SSH_TARGET:?set NODE_SSH_TARGET}"
MCP_PROTOCOL_VERSION="${MCP_PROTOCOL_VERSION:-2025-11-25}"
OPERATION_PREFIX="${OPERATION_PREFIX:-hub-to-node-verify}"

ssh_args=(-T)
if [[ -n "${NODE_SSH_CONFIG:-}" ]]; then
  ssh_args+=(-F "$NODE_SSH_CONFIG")
fi

op_id="${OPERATION_PREFIX}-$(date +%s)"

# One ssh session, one stdio MCP conversation: initialize, list tools,
# then call new4_node and a harmless new4_shell_exec with an operation id.
requests=$(cat <<JSON
{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"${MCP_PROTOCOL_VERSION}","capabilities":{},"clientInfo":{"name":"new4-handoff","version":"0.1"}}}
{"jsonrpc":"2.0","method":"notifications/initialized"}
{"jsonrpc":"2.0","id":2,"method":"tools/list"}
{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"new4_node","arguments":{}}}
{"jsonrpc":"2.0","id":4,"method":"tools/call","params":{"name":"new4_shell_exec","arguments":{"node_id":"${NODE_ID}","command":"uname -sr","operation_id":"${op_id}"}}}
JSON
)

# shellcheck disable=SC2029  # NODE_SSH_TARGET is the host, not a remote command
out=$(printf '%s\n' "$requests" | ssh "${ssh_args[@]}" "$NODE_SSH_TARGET")

check() {
  local id="$1" label="$2"
  if command -v jq >/dev/null 2>&1; then
    if printf '%s\n' "$out" | jq -e --argjson id "$id" 'select(.id == $id) | has("result") and ((.result.isError // false) | not)' >/dev/null; then
      echo "PASS  $label"
    else
      echo "FAIL  $label"; return 1
    fi
  else
    if grep -q "\"id\":${id}," <<<"$out"; then
      echo "SEEN  $label (install jq for a real check)"
    else
      echo "FAIL  $label"; return 1
    fi
  fi
}

status=0
check 1 "MCP initialize handshake" || status=1
check 2 "tools/list discovery" || status=1
check 3 "new4_node identity" || status=1
check 4 "new4_shell_exec with receipt ($op_id)" || status=1
exit "$status"
