defmodule Hoarder.HordeCrdtTracer do
  use GenServer

  require Logger

  @retry_ms 200

  @spec start_link(keyword()) :: GenServer.on_start()
  def start_link(opts) do
    GenServer.start_link(__MODULE__, opts)
  end

  @impl GenServer
  def init(opts) do
    state = %{crdt_name: Keyword.fetch!(opts, :crdt_name), traced_pid: nil}

    send(self(), :attach)

    {:ok, state}
  end

  @impl GenServer
  def handle_info(:attach, state) do
    case Process.whereis(state.crdt_name) do
      nil ->
        Process.send_after(self(), :attach, @retry_ms)
        {:noreply, state}

      pid ->
        _ = :erlang.trace(pid, true, [:send, :receive, {:tracer, self()}])
        Process.monitor(pid)

        Logger.debug(fn ->
          "[horde_crdt] tracing name=#{inspect(state.crdt_name)} pid=#{inspect(pid)} node=#{inspect(node(pid))}"
        end)

        {:noreply, %{state | traced_pid: pid}}
    end
  end

  def handle_info({:DOWN, _ref, :process, pid, reason}, %{traced_pid: pid} = state) do
    Logger.debug(fn ->
      "[horde_crdt] trace target down name=#{inspect(state.crdt_name)} pid=#{inspect(pid)} reason=#{inspect(reason)}"
    end)

    send(self(), :attach)

    {:noreply, %{state | traced_pid: nil}}
  end

  def handle_info({:trace, pid, :send, msg, to}, state) do
    maybe_log_trace(:send, pid, msg, to)
    {:noreply, state}
  end

  def handle_info({:trace, pid, :receive, msg}, state) do
    maybe_log_trace(:receive, pid, msg, nil)
    {:noreply, state}
  end

  def handle_info(_msg, state), do: {:noreply, state}

  defp maybe_log_trace(direction, pid, msg, to) do
    case summarize_message(msg) do
      nil ->
        :ok

      summary ->
        Logger.debug(fn ->
          "[horde_crdt] direction=#{direction} pid=#{inspect(pid)} node=#{inspect(node(pid))} to=#{inspect(to)} summary=#{inspect(summary, pretty: true)}"
        end)
    end
  end

  defp summarize_message({:set_neighbours, neighbours}) do
    %{message: :set_neighbours, neighbours: Enum.map(neighbours, &inspect/1)}
  end

  defp summarize_message({:get_diff, diff, keys}) do
    %{
      message: :get_diff,
      from: inspect(diff.from),
      to: inspect(diff.to),
      originator: inspect(diff.originator),
      dots_count: count_items(diff.dots),
      keys_count: length(keys),
      keys: Enum.map(keys, &inspect/1)
    }
  end

  defp summarize_message({:diff, delta, keys}) when is_map(delta) and is_list(keys) do
    %{
      message: :diff,
      phase: :payload,
      dots_count: count_items(Map.get(delta, :dots)),
      keys_count: length(keys),
      keys: Enum.map(keys, &inspect/1)
    }
  end

  defp summarize_message(_msg), do: nil

  defp count_items(%MapSet{} = map_set), do: MapSet.size(map_set)
  defp count_items(map) when is_map(map), do: map_size(map)
  defp count_items(list) when is_list(list), do: length(list)
  defp count_items(_other), do: :unknown
end
