defmodule Hoarder.Experiment do
  @moduledoc """
  Helpers to run a distributed Horde.Registry experiment from IEx.

  A `client_id` is any atom/string/integer you want to identify a logical client.
  Each connected client is represented by a GenServer process registered in
  `Hoarder.Registry` under `{:client, client_id}`.
  """

  alias Hoarder.Experiment.Client

  @spec connect(term()) :: DynamicSupervisor.on_start_child()
  def connect(client_id) do
    spec = {Client, client_id: client_id}
    DynamicSupervisor.start_child(Hoarder.ClientSupervisor, spec)
  end

  @spec disconnect(term()) :: :ok | {:error, :not_found}
  def disconnect(client_id) do
    case Horde.Registry.lookup(Hoarder.Registry, client_key(client_id)) do
      [{pid, _meta}] ->
        _ = DynamicSupervisor.terminate_child(Hoarder.ClientSupervisor, pid)
        :ok

      [] ->
        {:error, :not_found}
    end
  end

  @spec where(term()) :: {:ok, map()} | {:error, :not_found}
  def where(client_id) do
    case Horde.Registry.lookup(Hoarder.Registry, client_key(client_id)) do
      [{pid, meta}] ->
        {:ok,
         %{
           client_id: client_id,
           pid: pid,
           node: node(pid),
           connected_via: meta.connected_via,
           connected_at: meta.connected_at
         }}

      [] ->
        {:error, :not_found}
    end
  end

  @spec ping(term(), term(), timeout()) :: {:ok, map()} | {:error, term()}
  def ping(from_client_id, to_client_id, timeout \\ 2_000) do
    call_timeout = timeout + 500

    with {:ok, from_pid} <- pid_for(from_client_id),
         {:ok, reply} <-
           GenServer.call(from_pid, {:ping_client, to_client_id, timeout}, call_timeout) do
      {:ok, reply}
    else
      {:error, _} = error -> error
      {:exit, reason} -> {:error, reason}
    end
  catch
    :exit, reason ->
      {:error, reason}
  end

  @spec connect_node(atom()) :: true | false | :ignored
  def connect_node(node_name) when is_atom(node_name) do
    Node.connect(node_name)
  end

  @spec connect_nodes([atom()]) :: [{atom(), true | false | :ignored}]
  def connect_nodes(node_names) when is_list(node_names) do
    Enum.map(node_names, fn node_name ->
      {node_name, connect_node(node_name)}
    end)
  end

  @spec status() :: map()
  def status do
    members = Horde.Cluster.members(Hoarder.Registry)

    clients =
      Horde.Registry.select(Hoarder.Registry, [
        {{{:client, :"$1"}, :"$2", :"$3"}, [], [{{:"$1", :"$2", :"$3"}}]}
      ])
      |> Enum.map(fn {client_id, pid, meta} ->
        %{
          client_id: client_id,
          pid: pid,
          node: node(pid),
          connected_via: meta.connected_via,
          connected_at: meta.connected_at
        }
      end)
      |> Enum.sort_by(& &1.client_id)

    %{
      self_node: Node.self(),
      connected_nodes: Node.list() |> Enum.sort(),
      registry_members: Enum.sort(members),
      clients: clients
    }
  end

  defp pid_for(client_id) do
    case Horde.Registry.lookup(Hoarder.Registry, client_key(client_id)) do
      [{pid, _meta}] -> {:ok, pid}
      [] -> {:error, {:client_not_found, client_id}}
    end
  end

  defp client_key(client_id), do: {:client, client_id}
end
