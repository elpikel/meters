defmodule MetersWeb.BlogHTML do
  @moduledoc """
  Templates and helpers for BlogController.
  """
  use MetersWeb, :html

  embed_templates "blog_html/*"

  def format_date(date), do: Calendar.strftime(date, "%d.%m.%Y")

  @doc "Article, breadcrumb and FAQ structured data (schema.org) for an article page."
  def structured_data(article, url) do
    base = MetersWeb.Endpoint.url()

    %{
      "@context" => "https://schema.org",
      "@graph" => [
        %{
          "@type" => "Article",
          "@id" => url <> "#article",
          "mainEntityOfPage" => url,
          "headline" => article.title,
          "description" => article.meta_description,
          "keywords" => article.keywords,
          "inLanguage" => "pl-PL",
          "datePublished" => Date.to_iso8601(article.published_at),
          "dateModified" => Date.to_iso8601(article.updated_at),
          "author" => %{
            "@type" => "LegalService",
            "@id" => article.author_url <> "#organization",
            "name" => article.author,
            "url" => article.author_url
          },
          "publisher" => %{
            "@type" => "Organization",
            "name" => "Martwe Metry",
            "url" => base <> "/"
          }
        },
        %{
          "@type" => "BreadcrumbList",
          "itemListElement" => [
            %{
              "@type" => "ListItem",
              "position" => 1,
              "name" => "Martwe Metry",
              "item" => base <> "/"
            },
            %{
              "@type" => "ListItem",
              "position" => 2,
              "name" => "Blog",
              "item" => base <> "/blog"
            },
            %{"@type" => "ListItem", "position" => 3, "name" => article.title, "item" => url}
          ]
        },
        %{
          "@type" => "FAQPage",
          "mainEntity" =>
            Enum.map(article.faqs, fn faq ->
              %{
                "@type" => "Question",
                "name" => faq.question,
                "acceptedAnswer" => %{"@type" => "Answer", "text" => faq.answer}
              }
            end)
        }
      ]
    }
  end
end
