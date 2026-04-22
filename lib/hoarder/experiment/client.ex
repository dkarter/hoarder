defmodule Hoarder.Experiment.Client do
  use GenServer

  require Logger

  @type state :: %{client_id: term()}

  @spec start_link(keyword()) :: GenServer.on_start()
  def start_link(opts) do
    client_id = Keyword.fetch!(opts, :client_id)
    meta = registration_meta(client_id)

    GenServer.start_link(__MODULE__, %{client_id: client_id},
      name: {:via, Horde.Registry, {Hoarder.Registry, client_key(client_id), meta}}
    )
  end

  @impl true
  def init(state), do: {:ok, state}

  @impl true
  def handle_call({:ping_client, target_client_id, timeout}, _from, state) do
    case Horde.Registry.lookup(Hoarder.Registry, client_key(target_client_id)) do
      [{target_pid, _target_meta}] ->
        ref = make_ref()
        started_at = System.monotonic_time(:millisecond)

        send(target_pid, {:ping, self(), ref, state.client_id, node()})

        result =
          receive do
            {:pong, ^ref, pong_payload} ->
              Logger.info(fn -> "got pong from #{inspect(pong_payload.responder_client_id)}" end)

              {:ok,
               %{
                 requester_client_id: state.client_id,
                 requester_node: node(),
                 target_client_id: target_client_id,
                 target_pid: target_pid,
                 target_node: node(target_pid),
                 round_trip_ms: System.monotonic_time(:millisecond) - started_at,
                 pong: pong_payload
               }}
          after
            timeout -> {:error, :timeout}
          end

        {:reply, result, state}

      [] ->
        {:reply, {:error, {:client_not_found, target_client_id}}, state}
    end
  end

  @impl true
  def handle_info({:ping, from_pid, ref, from_client_id, from_node}, state) do
    Logger.info(fn -> "got ping from #{inspect(from_client_id)}" end)

    send(from_pid, {
      :pong,
      ref,
      %{
        responder_client_id: state.client_id,
        responder_node: node(),
        responder_pid: self(),
        received_from_client_id: from_client_id,
        received_from_node: from_node,
        responded_at: DateTime.utc_now() |> DateTime.truncate(:millisecond)
      }
    })

    {:noreply, state}
  end

  defp client_key(client_id), do: {:client, client_id}

  defp registration_meta(client_id) do
    %{
      client_id: client_id,
      connected_via: node(),
      connected_at: DateTime.utc_now() |> DateTime.truncate(:millisecond)
    }
  end
end
