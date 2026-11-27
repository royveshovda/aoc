defmodule AocClientTest do
  use ExUnit.Case, async: true

  @solved_page """
  <html><body>
  <header><div><h1 class="title-global"><a href="/">Advent of Code</a></h1>
  <div class="user">someone <span class="star-count">2*</span></div></div></header>
  <main>
  <article class="day-desc"><h2>--- Day 1: Test Day ---</h2>
  <p>Find the <em>sum</em> of the <a href="/2025/day/1/input">numbers</a>:</p>
  <pre><code>1
  2
  3
  </code></pre>
  <ul><li>Item <code>a</code></li></ul>
  </article>
  <p>Your puzzle answer was <code>6</code>.</p>
  <article class="day-desc"><h2 id="part2">--- Part Two ---</h2><p>Now multiply.</p></article>
  <p>Your puzzle answer was <code>6x</code>.</p>
  <p class="day-success">Both parts of this puzzle are complete! They provide two gold stars: **</p>
  </main></body></html>
  """

  @anonymous_page """
  <html><body><header><div><h1 class="title-global"><a href="/">Advent of Code</a></h1></div></header>
  <main><article class="day-desc"><h2>--- Day 2: Anon ---</h2><p>Text</p></article>
  <p>To play, please identify yourself via one of these services:</p></main></body></html>
  """

  test "parses a fully solved day" do
    s = AocClient.parse_day_page(@solved_page, 2025, 1)
    assert s.logged_in
    assert s.parts_solved == 2
    assert s.answers == ["6", "6x"]
    assert [p1, p2] = s.descriptions
    assert p1 =~ "## Day 1: Test Day"
    assert p1 =~ "**sum**"
    assert p1 =~ "```\n1\n2\n3\n```"
    assert p1 =~ "- Item `a`"
    assert p2 =~ "## Part Two"
  end

  test "detects a logged-out page" do
    s = AocClient.parse_day_page(@anonymous_page, 2025, 2)
    refute s.logged_in
    assert s.parts_solved == 0
    assert length(s.descriptions) == 1
  end

  test "final day: one answer plus completion counts as both parts" do
    html = """
    <main><div class="user">x</div><article class="day-desc"><h2>--- Day 12 ---</h2></article>
    <p>Your puzzle answer was <code>42</code>.</p>
    <p class="day-success">Both parts of this puzzle are complete! They provide two gold stars: **</p></main>
    """

    assert AocClient.parse_day_page(html, 2025, 12).parts_solved == 2
  end

  test "final day: exposes the hidden answer of the part 2 button" do
    html = """
    <main><div class="user">x</div><article class="day-desc"><h2>--- Day 12 ---</h2></article>
    <p>Your puzzle answer was <code>42</code>.</p>
    <article class="day-desc"><h2 id="part2">--- Part Two ---</h2><p>Push the button.</p></article>
    <form method="post" action="12/answer"><input type="hidden" name="level" value="2"/>
    <input type="hidden" name="answer" value="0"/><p>[<input type="submit" value="Finish"/>]</p></form>
    </main>
    """

    s = AocClient.parse_day_page(html, 2025, 12)
    assert s.parts_solved == 1
    assert s.final_answer == "0"
  end

  defp resp(text), do: "<html><body><main><article><p>#{text}</p></article></main></body></html>"

  test "classifies submission responses" do
    assert {:correct, _} =
             AocClient.classify_submission(
               resp("That's the right answer!  You are one gold star closer.")
             )

    assert {:wrong, :too_high, _} =
             AocClient.classify_submission(
               resp(
                 "That's not the right answer; your answer is too high.  Please wait one minute."
               )
             )

    assert {:wrong, :too_low, _} =
             AocClient.classify_submission(
               resp("That's not the right answer; your answer is too low.")
             )

    assert {:wrong, nil, _} =
             AocClient.classify_submission(
               resp("That's not the right answer.  If you're stuck...")
             )

    assert {:rate_limited, 41, _} =
             AocClient.classify_submission(
               resp(
                 "You gave an answer too recently; you have to wait.  You have 41s left to wait."
               )
             )

    assert {:rate_limited, 125, _} =
             AocClient.classify_submission(
               resp("You gave an answer too recently.  You have 2m 5s left to wait.")
             )

    assert {:already_solved, _} =
             AocClient.classify_submission(
               resp("You don't seem to be solving the right level.  Did you already complete it?")
             )

    assert {:error, {:unrecognised_response, _}} =
             AocClient.classify_submission(resp("Something new"))
  end
end
