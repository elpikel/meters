defmodule Meters.Blog.Article do
  @moduledoc """
  A blog article, parsed from a file in `priv/blog` (see `Meters.Blog`).

  Every `<h2>` gets an `id` and an entry in `toc`. The `<h2>` "Najczęstsze pytania"
  followed by `<h3>` questions fills `faqs`, used for FAQPage structured data.
  """

  @fields [
    :title,
    :excerpt,
    :meta_description,
    :keywords,
    :author,
    :author_url,
    :published_at,
    :updated_at
  ]

  @enforce_keys [:slug, :content | @fields]
  defstruct [:slug, :content, toc: [], faqs: []] ++ @fields

  @polish %{
    "ą" => "a",
    "ć" => "c",
    "ę" => "e",
    "ł" => "l",
    "ń" => "n",
    "ó" => "o",
    "ś" => "s",
    "ź" => "z",
    "ż" => "z"
  }

  @doc "Parses an article file. Raises when the header is malformed or incomplete."
  def parse!(slug, file) do
    {header, content} =
      case String.split(file, ~r/^---\s*$/m, parts: 3) do
        ["", header, content] -> {header, String.trim(content)}
        _ -> raise ArgumentError, "#{slug}: expected a header between two --- lines"
      end

    values = parse_header!(slug, header)

    attrs =
      Map.new(@fields, fn field ->
        case Map.get(values, Atom.to_string(field), "") do
          "" -> raise ArgumentError, "#{slug}: missing #{field}"
          value -> {field, cast(field, value)}
        end
      end)

    struct!(
      __MODULE__,
      Map.merge(attrs, %{
        slug: slug,
        content: add_heading_ids(content),
        toc: toc(content),
        faqs: faqs(content)
      })
    )
  end

  defp parse_header!(slug, header) do
    for line <- String.split(header, "\n", trim: true), into: %{} do
      case String.split(line, ":", parts: 2) do
        [key, value] -> {String.trim(key), String.trim(value)}
        _ -> raise ArgumentError, "#{slug}: malformed header line #{inspect(line)}"
      end
    end
  end

  defp cast(field, value) when field in [:published_at, :updated_at] do
    Date.from_iso8601!(value)
  end

  defp cast(_field, value), do: value

  defp add_heading_ids(content) do
    Regex.replace(~r{<h2>(.*?)</h2>}s, content, fn _, title ->
      ~s(<h2 id="#{slugify(text(title))}">#{title}</h2>)
    end)
  end

  defp toc(content) do
    for [_, title] <- Regex.scan(~r{<h2>(.*?)</h2>}s, content) do
      %{id: slugify(text(title)), title: text(title)}
    end
  end

  # The FAQ section runs from its <h2> to the next one; each <h3> in it opens a
  # question and everything up to the next <h3> is the answer.
  defp faqs(content) do
    case Regex.run(~r{<h2>Najczęstsze pytania</h2>(.*?)(?=<h2>|\z)}isu, content) do
      [_, section] ->
        for [_, question, answer] <-
              Regex.scan(~r{<h3>(.*?)</h3>(.*?)(?=<h3>|\z)}s, section) do
          %{question: text(question), answer: text(answer)}
        end

      nil ->
        []
    end
  end

  defp text(html) do
    html
    |> String.replace(~r/<[^>]+>/, "")
    |> String.replace(~r/\s+/u, " ")
    |> String.trim()
  end

  defp slugify(title) do
    title
    |> String.downcase()
    |> String.replace(Map.keys(@polish), &Map.fetch!(@polish, &1))
    |> String.replace(~r/[^a-z0-9]+/, "-")
    |> String.trim("-")
  end
end
