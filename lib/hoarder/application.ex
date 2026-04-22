defmodule Hoarder.Application do
  # See https://hexdocs.pm/elixir/Application.html
  # for more information on OTP Applications
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    children =
      [
        cluster_supervisor_child(),
        {Horde.Registry, [name: Hoarder.Registry, keys: :unique, members: :auto]},
        {Hoarder.HordeCrdtTracer, [crdt_name: Hoarder.Registry.Crdt]},
        {DynamicSupervisor, strategy: :one_for_one, name: Hoarder.ClientSupervisor}
      ]
      |> Enum.reject(&is_nil/1)

    # See https://hexdocs.pm/elixir/Supervisor.html
    # for other strategies and supported options
    opts = [strategy: :one_for_one, name: Hoarder.Supervisor]
    Supervisor.start_link(children, opts)
  end

  defp cluster_supervisor_child do
    if Node.alive?() do
      topologies = Application.fetch_env!(:hoarder, :topologies)
      {Cluster.Supervisor, [topologies, [name: Hoarder.ClusterSupervisor]]}
    end
  end
end
