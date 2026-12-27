defmodule MetersWeb.BlogControllerTest do
  use MetersWeb.ConnCase, async: true

  alias Meters.Blog

  test "GET /blog lists every article", %{conn: conn} do
    response = conn |> get(~p"/blog") |> html_response(200)

    for article <- Blog.list_articles() do
      assert response =~ ~s(href="/blog/#{article.slug}"), article.slug
    end
  end

  describe "GET /blog/:slug" do
    test "every article renders with one h1, one canonical and valid structured data", %{
      conn: conn
    } do
      for article <- Blog.list_articles() do
        response = conn |> get(~p"/blog/#{article.slug}") |> html_response(200)

        assert length(Regex.scan(~r/<h1[ >]/, response)) == 1, article.slug

        assert [[_, canonical]] =
                 Regex.scan(~r/<link[^>]*rel="canonical"[^>]*href="([^"]+)"/, response)

        assert String.ends_with?(canonical, "/blog/#{article.slug}")

        graph = structured_data(response)["@graph"]
        author = Enum.find(graph, &(&1["@type"] == "Article"))["author"]
        faq = Enum.find(graph, &(&1["@type"] == "FAQPage"))["mainEntity"]

        assert author["url"] == "https://kkadwokat.pl/"
        assert length(faq) == length(article.faqs)
        assert response =~ ~s(id="article-author-link" href="https://kkadwokat.pl/")
      end
    end

    test "links between articles resolve" do
      for article <- Blog.list_articles(),
          [_, slug] <- Regex.scan(~r{href="/blog/([^"#]+)"}, article.content) do
        assert Blog.get_article(slug), "#{article.slug} -> #{slug}"
      end
    end

    test "returns 404 for an unknown article", %{conn: conn} do
      assert conn |> get(~p"/blog/nie-ma-takiego-artykulu") |> html_response(404)
    end
  end

  test "the sitemap lists the blog and its articles", %{conn: conn} do
    body = conn |> get(~p"/sitemap.xml") |> response(200)

    assert body =~ "/blog</loc>"

    for article <- Blog.list_articles() do
      assert body =~ "/blog/#{article.slug}</loc>", article.slug
      assert body =~ "<lastmod>#{article.updated_at}</lastmod>", article.slug
    end
  end

  # The page's structured data block that holds a graph
  defp structured_data(html) do
    ~r{<script type="application/ld\+json">(.*?)</script>}s
    |> Regex.scan(html, capture: :all_but_first)
    |> Enum.map(fn [json] -> Jason.decode!(json) end)
    |> Enum.find(&Map.has_key?(&1, "@graph"))
  end
end
