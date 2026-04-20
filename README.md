# Hoarder

Tiny local experiment for `Horde.Registry` across 3 Elixir nodes.

Quick helper:

```bash
mix hoarder.demo
```

That command prints a copy/paste walkthrough for the full 3-node flow.

This project now uses `libcluster` (`Cluster.Strategy.Epmd`) to auto-connect
`n1@127.0.0.1`, `n2@127.0.0.1`, and `n3@127.0.0.1`.

## What this gives you

- Start three OTP nodes with `iex -S mix`.
- Connect logical clients (for example `"client_a"`, `"client_b"`) on different nodes.
- Discover where a client lives via distributed registry lookup.
- Send a `:ping` via `send/2` and receive `:pong` with responder node details.

## Start 3 nodes

Open 3 terminals in this project directory.

Terminal 1:

```bash
mise run node1
```

Terminal 2:

```bash
mise run node2
```

Terminal 3:

```bash
mise run node3
```

The `node1`, `node2`, and `node3` tasks launch these names and cookie values:

- `n1@127.0.0.1`
- `n2@127.0.0.1`
- `n3@127.0.0.1`
- cookie: `hoarder`

`libcluster` then auto-connects them. Give it a few seconds after startup.

## Verify the cluster

In node `n1`:

```elixir
Hoarder.status()
```

`members: :auto` is enabled for the Horde registry, so once nodes are connected
by libcluster, Horde membership converges automatically.

## Simulate two clients on different nodes

In node `n1`:

```elixir
Hoarder.connect("client_a")
Hoarder.where("client_a")
```

In node `n2`:

```elixir
Hoarder.connect("client_b")
Hoarder.where("client_a")
```

The second `where/1` call should show `client_a` and the node where it is hosted.

## Ping from client B to client A

Still in node `n2`:

```elixir
Hoarder.ping("client_b", "client_a")
```

Expected shape (values differ):

```elixir
{:ok,
 %{
   requester_client_id: "client_b",
   requester_node: :"n2@127.0.0.1",
   target_client_id: "client_a",
   target_node: :"n1@127.0.0.1",
   pong: %{
     responder_client_id: "client_a",
     responder_node: :"n1@127.0.0.1"
   }
 }}
```

Both `target_node` and `pong.responder_node` tell you which node answered.

## Handy helpers

- `Hoarder.connect(client_id)` - start/register a client process.
- `Hoarder.disconnect(client_id)` - stop that client process.
- `Hoarder.where(client_id)` - locate client PID/node from Horde registry.
- `Hoarder.ping(from_client_id, to_client_id, timeout \\ 2000)` - ping target client.
- `Hoarder.status()` - see visible nodes, Horde members, and connected clients.
