defmodule Meters.BlogTest do
  use ExUnit.Case, async: true

  alias Meters.Blog
  alias Meters.Blog.Article

  @services ~w(rozwod sprawy-rodzinne alimenty podzial-majatku upadlosc-konsumencka
    zawyzony-metraz sprawy-o-zaplate odszkodowania nieruchomosci sluzebnosc-przesylu
    prawa-konsumentow sprawy-spadkowe zachowek prawo-karne obsluga-przedsiebiorcow
    zakladanie-spolek umowy egzekucja-wierzytelnosci restrukturyzacja obsluga-korporacyjna
    nowe-technologie sukcesja-firm prawo-medyczne spory-gospodarcze rodo)

  @file_content """
  ---
  title: Tytuł: z dwukropkiem
  excerpt: Zajawka.
  meta_description: Opis.
  keywords: a, b
  author: Autor
  author_url: https://example.com/
  published_at: 2026-12-27
  updated_at: 2026-12-28
  ---
  <p>Wstęp.</p>
  <h2>Ile wynosi żądanie?</h2>
  <h3>To nie jest pytanie z FAQ</h3>
  <h2>Najczęstsze pytania</h2>
  <h3>Czy można?</h3>
  <p>Tak, <strong>można</strong>.</p>
  <h3>Kiedy?</h3>
  <p>Zawsze.</p>
  <h2>Kontakt</h2>
  <p>Koniec.</p>
  """

  describe "Article.parse!/2" do
    test "reads the header" do
      article = Article.parse!("slug", @file_content)

      assert article.slug == "slug"
      assert article.title == "Tytuł: z dwukropkiem"
      assert article.author_url == "https://example.com/"
      assert article.published_at == ~D[2026-12-27]
      assert article.updated_at == ~D[2026-12-28]
    end

    test "gives headings ids that match the table of contents" do
      article = Article.parse!("slug", @file_content)

      assert Enum.map(article.toc, & &1.id) == ~w(ile-wynosi-zadanie najczestsze-pytania kontakt)
      assert article.content =~ ~s(<h2 id="ile-wynosi-zadanie">Ile wynosi żądanie?</h2>)
    end

    test "takes questions from the FAQ section only" do
      assert Article.parse!("slug", @file_content).faqs == [
               %{question: "Czy można?", answer: "Tak, można."},
               %{question: "Kiedy?", answer: "Zawsze."}
             ]
    end

    test "raises when a header field is missing" do
      file = String.replace(@file_content, "excerpt: Zajawka.\n", "")

      assert_raise ArgumentError, "slug: missing excerpt", fn -> Article.parse!("slug", file) end
    end
  end

  describe "list_articles/0" do
    test "loads every file, newest first" do
      articles = Blog.list_articles()

      assert length(articles) == length(Path.wildcard("priv/blog/*.html"))

      dates = Enum.map(articles, & &1.published_at)
      assert dates == Enum.sort(dates, {:desc, Date})
    end

    test "every article links to existing services of the firm and gives both phone numbers" do
      for article <- Blog.list_articles() do
        services =
          Regex.scan(~r{href="https://kkadwokat.pl/uslugi/([^"]+)"}, article.content,
            capture: :all_but_first
          )

        assert services != [], article.slug
        assert List.flatten(services) -- @services == [], article.slug
        assert article.content =~ "tel:+48698359581", article.slug
        assert article.content =~ "tel:+48793102489", article.slug
        assert String.length(article.meta_description) <= 160, article.slug
        assert article.faqs != [], article.slug
      end
    end
  end

  test "get_article/1 returns nil for an unknown slug" do
    assert Blog.get_article("nie-ma") == nil
  end

  test "list_other_articles/2 leaves out the given article" do
    [article | _] = Blog.list_articles()
    others = Blog.list_other_articles(article, 3)

    assert length(others) == 3
    refute article in others
  end
end
