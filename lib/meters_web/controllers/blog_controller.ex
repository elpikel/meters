defmodule MetersWeb.BlogController do
  use MetersWeb, :controller

  alias Meters.Blog

  def index(conn, _params) do
    conn
    |> assign(:page_title, "Blog o metrażu mieszkań: umowa, odbiór, zwrot | Martwe Metry")
    |> assign(
      :meta_description,
      "Jak sprawdzić metraż w umowie z deweloperem, co wpisać do protokołu odbioru i jak odzyskać nadpłatę. Artykuły Kancelarii Adwokackiej Kraluk Kurkierewicz."
    )
    |> assign(:canonical_url, url(~p"/blog"))
    |> render(:index, articles: Blog.list_articles())
  end

  def show(conn, %{"slug" => slug}) do
    case Blog.get_article(slug) do
      nil ->
        conn
        |> put_status(:not_found)
        |> put_root_layout(false)
        |> put_view(html: MetersWeb.ErrorHTML)
        |> render(:"404")

      article ->
        conn
        |> assign(:page_title, article.title)
        |> assign(:meta_description, article.meta_description)
        |> assign(:canonical_url, url(~p"/blog/#{article.slug}"))
        |> assign(:og_type, "article")
        |> render(:show, article: article, other_articles: Blog.list_other_articles(article))
    end
  end
end
