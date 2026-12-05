defmodule QiitaArticles.MixProject do
  use Mix.Project

  # Holds the dependencies of bin/normalize-filenames.exs so that Dependabot
  # can keep them up to date. Run the script with:
  #
  #     mix deps.get
  #     mix run bin/normalize-filenames.exs
  def project do
    [
      app: :qiita_articles,
      version: "0.1.0",
      elixir: "~> 1.20",
      deps: deps()
    ]
  end

  defp deps do
    [
      {:req, "~> 0.7"},
      {:yaml_front_matter, "~> 1.0"},
      {:zarex, "~> 1.0"}
    ]
  end
end
