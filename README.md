# new4-handoff

Proof of concept: a repeatable, receipted procedure for handing a new Linux
node over to a New4 fabric hub, so an agent on the hub can drive it through
MCP over ssh.

## What it demonstrates

- A node joins the fabric with a small, reversible set of changes (gateway
  user service, sshd, hub keys) and no storage or bootloader changes.
- The hub proves the handoff end to end: stdio MCP `initialize`, `tools/list`,
  and a tool call carrying an `operation_id` that the gateway records in a
  hash-chained receipt.
- The result is captured as a structured bootstrap receipt, and every change
  has a documented rollback.

## How it works

The target runs the realmdoor gateway as an MCP server on stdio. The hub
reaches it with `ssh -T <alias>`, so one ssh session carries one MCP
conversation. `scripts/validate-node.sh` sends the handshake and test calls
and checks each JSON-RPC response.

## Run it

```bash
cp config/handoff.env.example config/handoff.env   # edit the placeholders
scripts/validate-node.sh config/handoff.env
```

Requires `bash`, `ssh` and (for real pass/fail checks) `jq`, plus a target
already running the gateway.

## Layout

- `docs/NODE-ONBOARDING.md` - onboarding steps, validation checklist, rollback
- `config/handoff.env.example` - placeholder configuration
- `scripts/validate-node.sh` - hub-side validation
- `examples/bootstrap-receipt.example.json` - receipt shape with placeholder values

## Status

Proof of concept. Host names, addresses and identities are placeholders.
