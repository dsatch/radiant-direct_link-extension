require "test_helper"

class FinderTest < ActionDispatch::IntegrationTest
  include TestPages

  setup do
    @home = page("Kauri Club", slug: "/", body: "Welcome")
    @species = page("Species", parent: @home, body: "All of them")
    @macrocarpa = page("Macrocarpa", parent: @species, body: "<p class=\"grey\">Dries well &amp; saws <b>easily</b></p>")
    @trials = page("Trials of macrocarpa", parent: @home, slug: "trials", status: 1, published_at: nil, body: "x")
    @totara = page("Tōtara", parent: @species, slug: "totara", body: "Ngā rākau, <r:children:each>x</r:children:each>")
    admin_sign_in
  end

  def find(query, **extra)
    get "/admin/pages/find", params: { q: query, **extra }
    css_select(".found_pages td.name").map { _1.text.squish }
  end
  def titles(query, **) = RadiantDirectLink::Finder.new(query, **).results.map { _1.page.title }

  test "the box is above the page list, and finds pages to edit" do
    get "/admin/pages"
    assert_select "form.find_page[action='/admin/pages/find'] input[name=q]"
    assert_select ".page#page_#{@home.id}"
    assert_equal ["Macrocarpa /species/macrocarpa/", "Trials of macrocarpa /trials/"], find("macro")
    assert_response :success
    assert_select "#found_#{@macrocarpa.id} a[href='/admin/pages/#{@macrocarpa.id}/edit']", "Macrocarpa"
    assert_select "#found_#{@trials.id} .draft_status", "Draft"
    assert_select "input[name=q][value=macro]"
    assert_select "#navigation .current", "Content"
    assert_select "#more", 0
  end

  test "by part of a title or address, in any order, whatever the capitals and accents" do
    assert_equal ["Trials of macrocarpa"], titles("carpa TRIAL")
    assert_equal ["Tōtara"], titles("totara")
    assert_equal ["Tōtara"], titles("tŌtara")
    assert_equal ["Species", "Macrocarpa", "Tōtara"], titles("species")
    assert_equal ["Macrocarpa"], titles("species/macro")
    assert_empty titles("species trials")
    assert_empty titles("100%_\\")
  end

  test "by an id, or an address copied from the browser" do
    assert_equal ["Macrocarpa"], titles(@macrocarpa.id.to_s).first(1)
    assert_equal ["Macrocarpa"], titles("https://www.example.org/species/macrocarpa/?page=2#top")
    assert_equal "Species", titles("https://www.example.org/species").first
    assert_equal ["Kauri Club"], titles("https://www.example.org")
    assert_equal ["Kauri Club"], titles("/")
  end

  test "as JSON, for an editor's links" do
    get "/admin/pages/find.json", params: { q: "macro" }
    assert_equal "application/json", response.media_type
    first, second = response.parsed_body["pages"]
    assert_equal({ "id" => @macrocarpa.id, "title" => "Macrocarpa", "path" => "/species/macrocarpa/",
                   "parts" => @macrocarpa.parts.map(&:name),
                   "href" => "<r:find id='#{@macrocarpa.id}'><r:path/></r:find>" }, first)
    assert_equal ["Trials of macrocarpa", "Draft"], second.values_at("title", "status")
    get "/admin/pages/find.json", params: { q: @totara.id }
    assert_equal @totara.id, response.parsed_body["pages"].first["id"]
    get "/admin/pages/find.json", params: { q: " " }
    assert_equal({ "pages" => [] }, response.parsed_body)
  end

  test "a link still works when its page moves" do
    link = %(<a href="<r:find id='#{@macrocarpa.id}'><r:path/></r:find>#top">Macrocarpa</a>)
    assert_equal %(<a href="/species/macrocarpa/#top">Macrocarpa</a>), render_tags(@home, link)
    @macrocarpa.update!(parent: @home, slug: "conifer")
    assert_equal %(<a href="/conifer/#top">Macrocarpa</a>), render_tags(@home, link)
  end

  test "somebody who can't add tags is given the page's address" do
    Page.define_method(:editable_by_reader?) { |_| false }
    href = -> { get("/admin/pages/find.json", params: { q: "totara" }) && response.parsed_body["pages"].first["href"] }
    assert_match "<r:find", href.call, "an administrator"
    admin_sign_in("editor", admin: false)
    assert_equal "/species/totara/", href.call
  ensure
    Page.remove_method(:editable_by_reader?)
  end

  test "nobody signed out can search" do
    get "/admin/logout"
    get "/admin/pages/find.json", params: { q: "macro" }
    assert_no_match "Macrocarpa", response.body
    refute_equal 200, response.status
  end

  test "the best match comes first" do
    page("Pine", parent: @home)
    page("Pine nuts", parent: @home, slug: "nuts")
    page("Growing pine", parent: @home, slug: "a")
    page("Alpine", parent: @home, slug: "b")
    page("Other", parent: @home, slug: "pine-other")
    assert_equal ["Pine", "Pine nuts", "Growing pine", "Alpine", "Other"], titles("pine")
  end

  test "looking in the text as well" do
    assert_empty find("saws easily")
    assert_select "#none", /“saws easily” in its title or address/
    assert_select "#look_in_words[href*='words=1']"
    assert_equal ["Macrocarpa /species/macrocarpa/ Dries well & saws easily"], find("saws easily", words: "1")
    assert_select "input[type=hidden][name=words]"
    assert_empty find("grey", words: "1"), "not in the page's code"
    page("Fire", parent: @home, body: "It don&rsquo;t burn&nbsp;easily, says T&#333;mas")
    assert_equal ["Fire"], titles("don’t burn easily tomas", words: true)
    assert_equal ["Tōtara"], titles("nga rakau", words: true)
    assert_equal ["Tōtara"], titles("r:children", words: true)
    assert_equal ["Macrocarpa", "Trials of macrocarpa"], titles("macrocarpa", words: true)
  end

  test "what's typed or found can't be code" do
    page("<script>alert(1)</script>", parent: @home, slug: "odd", body: "&lt;img src=x onerror=alert(2)&gt; oddly")
    find("<script>alert(1)", words: "1")
    assert_no_match(/<script>alert/, response.body)
    find("oddly", words: "1")
    assert_no_match(/<img src=x/, response.body)
    get "/admin/pages/find", params: { q: { a: "b" } }
    assert_response :success
  end

  test "only the first fifty" do
    55.times { page("Log #{_1}", parent: @home) }
    assert_equal 50, find("log").size
    assert_select "#more", /first 50/
  end

  test "nothing typed goes to the page list, and it's only for people logged in" do
    get "/admin/pages/find", params: { q: "  " }
    assert_redirected_to "/admin/pages"
    reset!
    get "/admin/pages/find", params: { q: "macro" }
    assert_redirected_to "/admin/login"
  end

  test "somebody kept to their groups' pages can't open others, or search their text" do
    allowed = @totara.id
    Page.define_method(:editable_by_reader?) { |_| id == allowed }
    Object.const_set(:RadiantReader, Module.new).const_set(:Reader, Class.new { def self.for_user(_) = new })
    reset!
    admin_sign_in("lee", admin: false, designer: false)
    assert_equal ["Tōtara /species/totara/"], find("totara")
    assert_select "#found_#{@totara.id} td.name a", 1
    assert_equal 2, find("macro").size
    assert_select ".found_pages td.name a", 0
    assert_empty find("saws", words: "1")
    assert_equal 1, find("rakau", words: "1").size
  ensure
    Page.remove_method(:editable_by_reader?)
    Object.send(:remove_const, :RadiantReader)
  end
end
