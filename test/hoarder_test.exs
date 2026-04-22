defmodule HoarderTest do
  use ExUnit.Case
  import ExUnit.CaptureLog

  doctest Hoarder

  test "greets the world" do
    assert Hoarder.hello() == :world
  end

  test "ping logs on both receiver and sender" do
    sender_id = "sender-#{System.unique_integer([:positive])}"
    receiver_id = "receiver-#{System.unique_integer([:positive])}"

    on_exit(fn ->
      _ = Hoarder.disconnect(sender_id)
      _ = Hoarder.disconnect(receiver_id)
    end)

    assert {:ok, _pid} = Hoarder.connect(sender_id)
    assert {:ok, _pid} = Hoarder.connect(receiver_id)

    log =
      capture_log([level: :info], fn ->
        assert {:ok, reply} = Hoarder.ping(sender_id, receiver_id)
        assert reply.requester_client_id == sender_id
        assert reply.target_client_id == receiver_id
        assert reply.pong.responder_client_id == receiver_id
      end)

    assert log =~ "got ping from #{inspect(sender_id)}"
    assert log =~ "got pong from #{inspect(receiver_id)}"
  end
end
