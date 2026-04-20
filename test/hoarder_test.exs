defmodule HoarderTest do
  use ExUnit.Case
  doctest Hoarder

  test "greets the world" do
    assert Hoarder.hello() == :world
  end
end
