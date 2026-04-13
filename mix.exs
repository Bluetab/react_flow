defmodule ReactFlow.MixProject do
  use Mix.Project

  def project do
    [
      app: :react_flow,
      version: "0.1.0",
      description: description(),
      elixir: "~> 1.19",
      start_permanent: Mix.env() == :prod,
      package: package(),
      deps: deps()
    ]
  end

  # Run "mix help compile.app" to learn about applications.
  def application do
    [
      extra_applications: [:logger]
    ]
  end

  # Run "mix help deps" to learn about dependencies.
  defp deps do
    [
      {:igniter, "~> 0.7", optional: true}
    ]
  end

  defp description do
    "Igniter installer that adds LiveReact and React Flow to Phoenix applications."
  end

  defp package do
    [
      licenses: ["MIT"],
      links: %{
        "GitHub" => "https://github.com/bluetab/react_flow"
      }
    ]
  end
end
