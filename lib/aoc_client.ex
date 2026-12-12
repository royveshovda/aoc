defmodule AocClient do
  @moduledoc """
  Small Advent of Code client used by the automation tasks
  (`mix aoc.puzzle`, `mix aoc.status`, `mix aoc.submit`).

  `mix aoc.get` uses it for inputs and examples. It also covers:

    * reading the puzzle description for part 1 and (once unlocked) part 2
    * reading which parts are solved and the accepted answers
    * submitting an answer and classifying the response

  It follows the AoC automation guidelines: an identifying User-Agent, no
  retries in a loop, and callers are expected to cache what they fetch.
  """

  @base "https://adventofcode.com"
  @user_agent "github.com/royveshovda/aoc (automated runner; contact via repository)"

  @type status :: %{
          year: pos_integer(),
          day: pos_integer(),
          available: boolean(),
          logged_in: boolean(),
          parts_solved: 0..2,
          answers: [String.t()],
          final_answer: String.t() | nil,
          descriptions: [String.t()],
          examples: [[String.t()]]
        }

  # ---------------------------------------------------------------------------
  # Public API
  # ---------------------------------------------------------------------------

  @doc """
  Fetch the day page and summarise it. Returns `{:ok, status}` or `{:error, reason}`.

  In rehearsal mode (see `AocRehearsal`) the result is masked so that an
  already-solved day looks unsolved.
  """
  @spec status(pos_integer(), pos_integer()) :: {:ok, status} | {:error, term()}
  def status(year, day) do
    with {:ok, status} <- real_status(year, day) do
      {:ok, if(AocRehearsal.active?(), do: AocRehearsal.mask(status), else: status)}
    end
  end

  @doc "Like `status/2`, but never masked. Only `AocRehearsal` should need this."
  def real_status(year, day) do
    case get("/#{year}/day/#{day}") do
      {:ok, 200, html} -> {:ok, parse_day_page(html, year, day)}
      {:ok, 404, _} -> {:ok, unavailable(year, day)}
      {:ok, code, body} -> {:error, {:http, code, String.slice(body, 0, 200)}}
      {:error, reason} -> {:error, reason}
    end
  end

  @doc """
  Submit `answer` for `part` (1 or 2).

  Returns one of:

    * `{:correct, message}`
    * `{:wrong, hint, message}` where hint is `:too_high`, `:too_low` or `nil`
    * `{:rate_limited, wait_seconds | nil, message}`
    * `{:already_solved, message}`
    * `{:error, reason}`
  """
  def submit(year, day, part, answer) when part in [1, 2] do
    if AocRehearsal.active?(),
      do: AocRehearsal.submit(year, day, part, answer),
      else: post_answer(year, day, part, answer)
  end

  defp post_answer(year, day, part, answer) do
    body = URI.encode_query(%{"level" => Integer.to_string(part), "answer" => to_string(answer)})

    case post("/#{year}/day/#{day}/answer", body) do
      {:ok, 200, html} -> classify_submission(html)
      {:ok, code, body} -> {:error, {:http, code, String.slice(body, 0, 200)}}
      {:error, reason} -> {:error, reason}
    end
  end

  @doc "Fetch the personal puzzle input. Returns `{:ok, text}` or `{:error, reason}`."
  def input(year, day) do
    case get("/#{year}/day/#{day}/input") do
      {:ok, 200, body} -> {:ok, body}
      {:ok, code, body} -> {:error, {:http, code, String.slice(body, 0, 200)}}
      {:error, reason} -> {:error, reason}
    end
  end

  @doc "The moment a puzzle unlocks: midnight EST (UTC-5), which is 05:00 UTC."
  def unlock_time(year, day), do: DateTime.new!(Date.new!(year, 12, day), ~T[05:00:00], "Etc/UTC")

  @doc false
  def classify_submission(html) do
    message = html |> article_texts() |> Enum.join("\n") |> String.trim()

    cond do
      message =~ "That's the right answer" ->
        {:correct, message}

      # The last day's part 2 has no answer; the site replies with this
      # instead of "That's the right answer" (2026 day 12).
      message =~ "finished every puzzle" ->
        {:correct, message}

      message =~ "That's not the right answer" ->
        hint =
          cond do
            message =~ "too high" -> :too_high
            message =~ "too low" -> :too_low
            true -> nil
          end

        {:wrong, hint, message}

      message =~ "You gave an answer too recently" ->
        {:rate_limited, parse_wait(message), message}

      message =~ "You don't seem to be solving the right level" ->
        {:already_solved, message}

      true ->
        {:error, {:unrecognised_response, message}}
    end
  end

  @doc false
  def parse_day_page(html, year, day) do
    {:ok, doc} = Floki.parse_document(html)

    articles = Floki.find(doc, "article.day-desc")
    descriptions = Enum.map(articles, &to_markdown/1)

    # Code blocks per part, in page order. Flattened, they number the example
    # files the same way `mix aoc.get` does (`input/<year>_<day>_example_<n>.txt`).
    examples =
      Enum.map(articles, fn article ->
        article |> Floki.find("pre code") |> Enum.map(&Floki.text/1)
      end)

    answers =
      doc
      |> Floki.find("main > p")
      |> Enum.filter(&(Floki.text(&1) =~ "Your puzzle answer was"))
      |> Enum.map(fn p -> p |> Floki.find("code") |> Floki.text() end)

    # The final day has no puzzle for part 2; finishing it shows a completion message.
    parts_solved =
      if length(answers) == 1 and html =~ "Both parts of this puzzle are complete",
        do: 2,
        else: length(answers)

    %{
      year: year,
      day: day,
      available: true,
      logged_in: Floki.find(doc, "div.user") != [],
      parts_solved: parts_solved,
      answers: answers,
      final_answer: final_answer(doc),
      descriptions: descriptions,
      examples: examples
    }
  end

  # On the last day, part 2 is a button: a form that posts a fixed hidden answer
  # once every other star is collected. Return that answer so it can be submitted.
  defp final_answer(doc) do
    doc
    |> Floki.find("main form")
    |> Enum.find_value(fn form ->
      case {Floki.find(form, "input[name=level]"), Floki.find(form, "input[name=answer]")} do
        {[_ | _], [answer | _]} ->
          if Floki.attribute(answer, "type") == ["hidden"],
            do: answer |> Floki.attribute("value") |> List.first()

        _ ->
          nil
      end
    end)
  end

  # ---------------------------------------------------------------------------
  # HTML -> Markdown (good enough for an LLM or a human to read)
  # ---------------------------------------------------------------------------

  @doc false
  def to_markdown(node), do: node |> md() |> IO.iodata_to_binary() |> tidy()

  defp md(text) when is_binary(text), do: text
  defp md({:comment, _}), do: ""

  defp md({"h2", _, children}),
    do: ["\n## ", children |> inline() |> String.replace(~r/^[-\s]+|[-\s]+$/, ""), "\n\n"]

  defp md({"p", _, children}), do: [Enum.map(children, &md/1), "\n\n"]

  defp md({"pre", _, children}),
    do: ["\n```\n", children |> Floki.text() |> String.trim_trailing(), "\n```\n\n"]

  defp md({"code", _, children}), do: ["`", Floki.text(children), "`"]
  defp md({"em", _, children}), do: ["**", Enum.map(children, &md/1), "**"]
  defp md({"ul", _, children}), do: ["\n", Enum.map(children, &md/1), "\n"]

  defp md({"li", _, children}),
    do: ["- ", Enum.map(children, &md/1) |> IO.iodata_to_binary() |> String.trim(), "\n"]

  defp md({"a", attrs, children}), do: ["[", Enum.map(children, &md/1), "](", href(attrs), ")"]

  defp md({"span", attrs, children}) do
    case List.keyfind(attrs, "title", 0) do
      {"title", title} -> [Enum.map(children, &md/1), " (", title, ")"]
      nil -> Enum.map(children, &md/1)
    end
  end

  defp md({_tag, _attrs, children}), do: Enum.map(children, &md/1)

  defp inline(children), do: children |> Enum.map(&md/1) |> IO.iodata_to_binary()

  defp href(attrs) do
    case List.keyfind(attrs, "href", 0) do
      {"href", "/" <> _ = path} -> @base <> path
      {"href", url} -> url
      nil -> ""
    end
  end

  defp tidy(text), do: text |> String.replace(~r/\n{3,}/, "\n\n") |> String.trim()

  # ---------------------------------------------------------------------------
  # Helpers
  # ---------------------------------------------------------------------------

  defp unavailable(year, day),
    do: %{
      year: year,
      day: day,
      available: false,
      logged_in: false,
      parts_solved: 0,
      answers: [],
      final_answer: nil,
      descriptions: [],
      examples: []
    }

  defp article_texts(html) do
    {:ok, doc} = Floki.parse_document(html)
    doc |> Floki.find("main article") |> Enum.map(&Floki.text/1)
  end

  defp parse_wait(message) do
    cond do
      m = Regex.run(~r/(\d+)m (\d+)s left to wait/, message) ->
        [_, mins, secs] = m
        String.to_integer(mins) * 60 + String.to_integer(secs)

      m = Regex.run(~r/(\d+)s left to wait/, message) ->
        m |> Enum.at(1) |> String.to_integer()

      m = Regex.run(~r/(\d+)m left to wait/, message) ->
        (m |> Enum.at(1) |> String.to_integer()) * 60

      true ->
        nil
    end
  end

  defp session do
    case System.get_env("AOC_TOKEN") do
      token when token in [nil, ""] -> raise "AOC_TOKEN is not set"
      token -> token
    end
  end

  defp headers do
    [
      {~c"User-Agent", String.to_charlist(@user_agent)},
      {~c"Cookie", String.to_charlist("session=" <> session())}
    ]
  end

  defp get(path), do: request(:get, {String.to_charlist(@base <> path), headers()})

  defp post(path, body) do
    request(
      :post,
      {String.to_charlist(@base <> path), headers(), ~c"application/x-www-form-urlencoded", body}
    )
  end

  defp request(method, req) do
    start_apps()

    ssl = [
      verify: :verify_peer,
      cacerts: :public_key.cacerts_get(),
      customize_hostname_check: [match_fun: :public_key.pkix_verify_hostname_match_fun(:https)]
    ]

    case :httpc.request(method, req, [ssl: ssl, timeout: 30_000], body_format: :binary) do
      {:ok, {{_, code, _}, _headers, body}} -> {:ok, code, body}
      {:error, reason} -> {:error, reason}
    end
  end

  defp start_apps do
    for app <- [:inets, :ssl], do: {:ok, _} = Application.ensure_all_started(app)
    :ok
  end
end
