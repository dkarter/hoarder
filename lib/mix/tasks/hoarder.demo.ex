defmodule Mix.Tasks.Hoarder.Demo do
  use Mix.Task

  @shortdoc "Prints a 3-node Horde.Registry demo script"

  @moduledoc """
  Prints step-by-step commands for the local 3-node Hoarder experiment.

      mix hoarder.demo
  """

  @impl Mix.Task
  def run(_args) do
    Mix.shell().info(instructions())
  end

  defp instructions do
    """
    Hoarder distributed demo (3 nodes)

    1) Open three terminals in this project directory and start nodes:

       # terminal 1
       mise run node1

       # terminal 2
       mise run node2

       # terminal 3
       mise run node3

    2) Wait a few seconds for libcluster to connect the nodes automatically.

       These tasks run nodes with:
       - n1@127.0.0.1
       - n2@127.0.0.1
       - n3@127.0.0.1
       - cookie: hoarder

    3) In node n1, verify the cluster:

       Hoarder.status()

    4) In node n1, create client A:

       Hoarder.connect("client_a")
       Hoarder.where("client_a")

    5) In node n2, create client B and ping A:

       Hoarder.connect("client_b")
       Hoarder.where("client_a")
       Hoarder.ping("client_b", "client_a")

    6) Check result:

       The ping response includes both `target_node` and `pong.responder_node`,
       which tell you exactly which node responded.
    """
  end
end
