defmodule Hoarder do
  @moduledoc """
  Entry points for the Horde registry experiment.
  """

  alias Hoarder.Experiment

  @doc """
  Hello world.

  ## Examples

      iex> Hoarder.hello()
      :world

  """
  def hello do
    :world
  end

  def connect(client_id), do: Experiment.connect(client_id)

  def disconnect(client_id), do: Experiment.disconnect(client_id)

  def where(client_id), do: Experiment.where(client_id)

  def ping(from_client_id, to_client_id, timeout \\ 2_000),
    do: Experiment.ping(from_client_id, to_client_id, timeout)

  def connect_node(node_name), do: Experiment.connect_node(node_name)

  def connect_nodes(node_names), do: Experiment.connect_nodes(node_names)

  def status, do: Experiment.status()
end
