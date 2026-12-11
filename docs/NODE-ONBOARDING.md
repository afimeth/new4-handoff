# Node onboarding and rollback

Generic procedure for handing a new Linux node over to a New4 fabric hub.
Names are conceptual: `workstation` is the hub, `mini-node` is the node being
added, `console-node` is an existing peer. Your values live in
`config/handoff.env` (copy from `config/handoff.env.example`).

## 1. Changes made on the target

1. Install the gateway runtime (Node.js + the realmdoor gateway) under
   `~/.local/share/new4/gateway` and enable it as a user service
   (`new4-realmdoor.service`, listening on `127.0.0.1:47847`).
2. Enable `sshd.service`.
3. Add the hub's fabric identities to `~/.ssh/authorized_keys`
   (for example `new4-fabric-hub@workstation`, `new4-fabric-health@workstation`).
4. Optional: join the private overlay network (e.g. Tailscale).
5. Storage and bootloader: no changes. Any other installed OS stays untouched.

## 2. Validation checklist

| Check | From | Pass condition |
| :--- | :--- | :--- |
| Runtime present | target | `node --version` prints a version |
| Gateway service | target | `systemctl --user is-active new4-realmdoor.service` is `active` |
| Stdio MCP handshake | hub -> target | `initialize` returns `serverInfo` and the requested protocol version |
| Tool discovery | hub -> target | `tools/list` returns the gateway's tools |
| Receipted execution | hub -> target | `new4_shell_exec` with an `operation_id` returns exit code 0 and a receipt |
| Existing peers | hub | `new4_fabric_status` reports every node `reachable: true` |

`scripts/validate-node.sh` runs the hub -> target checks in one ssh session.
Record the outcome in a receipt shaped like
`examples/bootstrap-receipt.example.json`. Keep receipts free of machine IDs,
boot IDs, partition UUIDs and hardware serials; they are not needed to prove
the handoff.

## 3. Rollback

Remove the hub identities only:

```bash
cp ~/.ssh/authorized_keys ~/.ssh/authorized_keys.bak
sed -i '/new4-fabric-hub@workstation/d;/new4-fabric-health@workstation/d' ~/.ssh/authorized_keys
[ -s ~/.ssh/authorized_keys ] || rm -f ~/.ssh/authorized_keys
```

Stop the gateway:

```bash
systemctl --user disable --now new4-realmdoor.service
```

Disable sshd if remote administration is no longer wanted:

```bash
sudo systemctl disable --now sshd.service
systemctl is-active sshd.service   # expected: inactive
```

Leave the overlay network (if it was joined):

```bash
sudo tailscale logout
sudo systemctl disable --now tailscaled.service
```
