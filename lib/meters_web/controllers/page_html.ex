defmodule MetersWeb.PageHTML do
  @moduledoc """
  This module contains pages rendered by PageController.

  See the `page_html` directory for all templates available.
  """
  use MetersWeb, :html

  embed_templates "page_html/*"

  @doc """
  Renders translated validation errors for a single form field, styled to
  match the landing page. Renders nothing when the field has no errors.
  """
  attr :field, Phoenix.HTML.FormField, required: true

  def field_error(assigns) do
    ~H"""
    <p :for={msg <- Enum.map(@field.errors, &translate_error/1)} class="field-err">
      {msg}
    </p>
    """
  end

  @doc """
  Renders JSON-LD structured data (schema.org) for the landing page:
  a WebSite/LegalService graph plus a FAQPage built from `faqs/0`, which
  makes the FAQ eligible for Google rich results.
  """
  def structured_data(assigns) do
    base = MetersWeb.Endpoint.url()

    graph = [
      %{
        "@type" => "WebSite",
        "@id" => base <> "/#website",
        "url" => base <> "/",
        "name" => "Martwe Metry",
        "inLanguage" => "pl-PL",
        "publisher" => %{"@id" => "https://kkadwokat.pl/#organization"}
      },
      %{
        "@type" => "LegalService",
        "@id" => "https://kkadwokat.pl/#organization",
        "name" => "Kraluk Kurkierewicz Adwokacka Spółka Partnerska",
        "url" => "https://kkadwokat.pl/",
        "sameAs" => "https://kkadwokat.pl/",
        "areaServed" => %{"@type" => "Country", "name" => "Polska"},
        "address" => %{
          "@type" => "PostalAddress",
          "streetAddress" => "ul. Strzelecka 7B",
          "postalCode" => "80-803",
          "addressLocality" => "Gdańsk",
          "addressCountry" => "PL"
        }
      },
      %{
        "@type" => "Service",
        "@id" => base <> "/#analiza-umowy",
        "name" => "Bezpłatna analiza umowy deweloperskiej — metry pod ścianami działowymi",
        "serviceType" => "Analiza prawna umowy deweloperskiej",
        "areaServed" => %{"@type" => "Country", "name" => "Polska"},
        "provider" => %{"@id" => "https://kkadwokat.pl/#organization"}
      },
      %{
        "@type" => "FAQPage",
        "@id" => base <> "/#faq",
        "mainEntity" =>
          Enum.map(faqs(), fn %{question: question, answer: answer} ->
            %{
              "@type" => "Question",
              "name" => question,
              "acceptedAnswer" => %{"@type" => "Answer", "text" => answer}
            }
          end)
      }
    ]

    json = Jason.encode!(%{"@context" => "https://schema.org", "@graph" => graph})
    assigns = assign(assigns, :json, json)

    ~H"""
    <script type="application/ld+json">
      <%= Phoenix.HTML.raw(@json) %>
    </script>
    """
  end

  @doc """
  Renders JSON-LD `Article` structured data for the "martwe metry" guide,
  attributed to the cooperating kancelaria (Kraluk Kurkierewicz) so search
  engines tie the expertise to their entity (kkadwokat.pl).
  """
  attr :title, :string, required: true
  attr :description, :string, required: true

  def guide_structured_data(assigns) do
    base = MetersWeb.Endpoint.url()
    url = base <> "/martwe-metry-w-mieszkaniu"

    kancelaria = %{
      "@type" => "LegalService",
      "@id" => "https://kkadwokat.pl/#organization",
      "name" => "Kraluk Kurkierewicz Adwokacka Spółka Partnerska",
      "url" => "https://kkadwokat.pl/",
      "sameAs" => "https://kkadwokat.pl/"
    }

    json =
      Jason.encode!(%{
        "@context" => "https://schema.org",
        "@type" => "Article",
        "@id" => url <> "#article",
        "mainEntityOfPage" => url,
        "url" => url,
        "headline" => assigns.title,
        "description" => assigns.description,
        "inLanguage" => "pl-PL",
        "about" => "Powierzchnia użytkowa lokalu a ściany działowe (PN-ISO 9836)",
        "author" => kancelaria,
        "publisher" => %{
          "@type" => "Organization",
          "name" => "Martwe Metry",
          "url" => base <> "/"
        }
      })

    assigns = assign(assigns, :json, json)

    ~H"""
    <script type="application/ld+json">
      <%= Phoenix.HTML.raw(@json) %>
    </script>
    """
  end

  @doc """
  FAQ entries with plain-text answers. Single source of truth shared by the
  rendered `<details>` list and the FAQPage structured data. `slug` feeds the
  DOM id and the Plausible `pytanie` event property. The optional `link`
  (`{url, label}`) is shown under the visible answer only.
  """
  def faqs do
    [
      %{
        slug: "co-to-jest",
        question: "Co to jest zawyżony metraż mieszkania?",
        answer:
          "To sytuacja, w której powierzchnia przyjęta do wyliczenia ceny jest większa niż powierzchnia użytkowa lokalu. Najczęściej deweloper wliczył do niej powierzchnię pod ścianami działowymi."
      },
      %{
        slug: "scianki-dzialowe",
        question: "Czy ścianki działowe wlicza się do powierzchni użytkowej?",
        answer:
          "Zależy od rodzaju ściany. Według normy PN-ISO 9836 powierzchnia pod stałymi ścianami działowymi nie należy do powierzchni użytkowej. Wlicza się tylko powierzchnię pod przepierzeniami, które można zdemontować i zamontować ponownie.",
        link:
          {"https://kkadwokat.pl/blog/zawyzony-metraz-scianki-dzialowe",
           "Zawyżony metraż przez ścianki działowe: omówienie orzecznictwa"}
      },
      %{
        slug: "ile-odzyskac",
        question: "Ile można odzyskać za zawyżony metraż mieszkania?",
        answer:
          "Różnicę powierzchni pomnożoną przez cenę za metr z umowy, plus odsetki. Przy 2,5 m² i cenie 11 000 zł za metr to 27 500 zł. W opublikowanych wyrokach sądy zasądzały od ok. 11 tys. do ok. 24 tys. zł na nabywcę."
      },
      %{
        slug: "komu-zwrot",
        question: "Czy każdemu należy się zwrot?",
        answer:
          "Nie. Wynik zależy od treści umowy, rodzaju ścian i wersji normy właściwej dla inwestycji. Zdarzają się też wyroki oddalające powództwa nabywców, dlatego każdą umowę trzeba ocenić osobno."
      },
      %{
        slug: "jak-sprawdzic",
        question: "Jak sprawdzić, czy deweloper zawyżył metraż?",
        answer:
          "Znajdź w umowie zapis o sposobie liczenia powierzchni, sprawdź rodzaj ścian w prospekcie informacyjnym i porównaj sumę powierzchni pomieszczeń z metrażem z umowy. Dokładny pomiar wykonuje geodeta."
      },
      %{
        slug: "czas",
        question: "Ile mam czasu na dochodzenie roszczenia?",
        answer:
          "Konsument ma co do zasady sześć lat, a termin kończy się z ostatnim dniem roku kalendarzowego. Im starsza umowa, tym mniej czasu, dlatego analizy nie warto odkładać."
      },
      %{
        slug: "przepisy-2026",
        question: "Czy nowe przepisy z 2026 r. obejmują moją umowę?",
        answer:
          "Od 13 lutego 2026 r. ustawa deweloperska nakazuje liczyć powierzchnię użytkową według Polskiej Normy. Dotyczy to umów zawartych od tego dnia. Starsze umowy ocenia się według wcześniejszych zasad, więc spory o nie pozostają aktualne."
      },
      %{
        slug: "podpis",
        question: "Czy podpisanie umowy i protokołu odbioru zamyka sprawę?",
        answer:
          "Niekoniecznie. Postanowienie umowy, które nie było indywidualnie uzgodnione i rażąco narusza interesy konsumenta, może zostać uznane za niedozwolone mimo podpisu."
      },
      %{
        slug: "dokumenty",
        question: "Jakie dokumenty są potrzebne do analizy?",
        answer:
          "Umowa deweloperska z załącznikami, akt notarialny, prospekt informacyjny, rzut lokalu i pomiar powykonawczy. Na początek wystarczy sama umowa i rzut."
      },
      %{
        slug: "koszt",
        question: "Ile kosztuje analiza umowy?",
        answer:
          "Analiza jest bezpłatna i do niczego nie zobowiązuje. Jeżeli w dokumentach jest podstawa do roszczenia, kancelaria przedstawia warunki prowadzenia sprawy przed podjęciem jakichkolwiek działań.",
        link:
          {"https://kkadwokat.pl/uslugi/zawyzony-metraz",
           "Zawyżony metraż mieszkania: jak kancelaria prowadzi sprawę"}
      },
      %{
        slug: "kto-analizuje",
        question: "Kto analizuje umowę?",
        answer:
          "Kancelaria adwokacka Kraluk Kurkierewicz z Gdańska, która prowadzi spory nabywców z deweloperami.",
        link: {"https://kkadwokat.pl/", "Kancelaria Kraluk Kurkierewicz"}
      },
      %{
        slug: "gdansk",
        question: "Czy muszę mieszkać w Gdańsku?",
        answer:
          "Nie. Dokumenty przesyłasz zdalnie, a konsument może pozwać dewelopera przed sąd właściwy dla swojego miejsca zamieszkania."
      }
    ]
  end
end
