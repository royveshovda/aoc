defmodule Aoc.MixProject do
  use Mix.Project

  def project do
    [
      app: :aoc,
      version: "0.1.0",
      elixir: "~> 1.19",
      deps: deps()
    ]
  end

  def application do
    [extra_applications: [:logger, :inets, :ssl, :public_key]]
  end

  defp deps do
    [
      # HTML parsing for AocClient (the AoC tooling itself is in lib/aoc_*.ex)
      {:floki, "~> 0.38"},
      {:nimble_parsec, "~> 1.4.2"},
      # {:arrays, "~> 2.1.1"}, # Temporarily disabled due to type_check incompatibility with Elixir 1.19
      {:heap, "~> 3.0"},
      {:mix_test_watch, "~> 1.4.0", only: :dev},
      {:credo, "~> 1.7", only: [:dev, :test], runtime: false}
    ]
  end
end
