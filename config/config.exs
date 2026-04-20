import Config

config :hoarder,
  topologies: [
    hoarder_local_epmd: [
      strategy: Cluster.Strategy.Epmd,
      config: [
        hosts: [
          :"n1@127.0.0.1",
          :"n2@127.0.0.1",
          :"n3@127.0.0.1"
        ]
      ]
    ]
  ]
