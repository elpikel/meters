defmodule Meters.Blog do
  @moduledoc """
  Blog articles.

  Articles are files in `priv/blog/<slug>.html`: a short header followed by the
  article HTML. They are read at compile time, so the site serves them from
  memory and an edit is an ordinary, reviewable change to a file.

      ---
      title: Article title
      excerpt: One or two sentences shown in lists.
      meta_description: Text for search results.
      keywords: first, second
      author: Author name
      author_url: https://example.com/
      published_at: 2026-12-27
      updated_at: 2026-12-27
      ---
      <p>Introduction.</p>
      <h2>First section</h2>

  To publish an article, add a file; the file name is the URL slug. Every header
  field is required. See `Meters.Blog.Article` for how the content is read.
  """

  alias Meters.Blog.Article

  @blog_dir Path.expand("../../priv/blog", __DIR__)
  @paths @blog_dir |> Path.join("*.html") |> Path.wildcard() |> Enum.sort()

  for path <- @paths, do: @external_resource(path)

  @articles @paths
            |> Enum.map(&Article.parse!(Path.basename(&1, ".html"), File.read!(&1)))
            |> Enum.sort_by(& &1.published_at, {:desc, Date})

  @by_slug Map.new(@articles, &{&1.slug, &1})

  # Recompile when an article file is added or removed (edits are covered by
  # @external_resource).
  @paths_hash :erlang.md5(@paths)

  def __mix_recompile__? do
    @blog_dir |> Path.join("*.html") |> Path.wildcard() |> Enum.sort() |> :erlang.md5() !=
      @paths_hash
  end

  @doc "All articles, newest first."
  def list_articles, do: @articles

  @doc "Returns the article with the given slug, or nil."
  def get_article(slug), do: Map.get(@by_slug, slug)

  @doc "The newest articles other than the given one, for cross-links."
  def list_other_articles(%Article{slug: slug}, limit \\ 3) do
    @articles |> Enum.reject(&(&1.slug == slug)) |> Enum.take(limit)
  end

  @doc "Date of the latest change to any article, or nil when there are none."
  def last_updated_on do
    @articles |> Enum.map(& &1.updated_at) |> Enum.max(Date, fn -> nil end)
  end
end
