require "test_helper"

class DirectLinkTest < ActionDispatch::IntegrationTest
  include TestPages

  setup do
    @home = page("Home", slug: "/")
    @about = page("About <us>", parent: @home, slug: "about", status: 1)
    @contact = page("Contact", parent: @about)
    Radiant::Config["dev.host"] = "dev.example.com"
    admin_sign_in
  end

  teardown { Radiant::Config["dev.host"] = nil }

  # Each link's text and address in a row of the editor.
  def row(name) = css_select(".direct_links .#{{ "admin" => "id", "site" => "title" }.fetch(name)} a").map { [_1.text, _1["href"]] }

  test "the editor's two rows of breadcrumbs" do
    get "/admin/pages/#{@contact.id}/edit"
    assert_response :success
    assert_equal [["Home", "/"], ["About <us>", "http://dev.example.com/about/"], ["Contact", "/about/contact/"]], row("site")
    assert_equal [@home, @about, @contact].map { [_1.id.to_s, "/admin/pages/#{_1.id}/edit"] }, row("admin")
    assert_equal ["Home", "About <us>", "Contact"], css_select(".direct_links .id a").map { _1["title"] }
    assert_select ".direct_links[data-controller=select-id] .id a[data-action='contextmenu->select-id#select']", 3
    assert_match "controllers/select_id_controller", css_select("script[type=importmap]").text
    assert_equal %w[Published Draft Published], css_select(".direct_links .title a").map { _1["title"] }
    assert_equal [@home, @about, @contact].map { "#{_1.id} #{_1.breadcrumb}" }, css_select(".direct_links .step").map { _1.text.gsub(">>", "").squish }
    assert_equal [2, 2, 0], css_select(".direct_links .step").map { _1.css(".separator").size }
    assert_select "h1 + .direct_links"
    assert_select "head style", /direct_links/
    assert_no_match(/\.direct_links/, css_select("body").text)
    get "/admin/pages/#{@home.id}/edit"
    assert_equal [["Home", "/"]], row("site")
  end

  test "the page's id is in the heading, to copy" do
    get "/admin/pages/#{@contact.id}/edit"
    assert_select "h1", 1
    assert_match(/\AEdit Page\s+#{@contact.id}\z/, css_select("h1").text.strip)
    assert_select "h1 [data-controller=copy-id] button[type=button][data-action='copy-id#copy']", @contact.id.to_s
    assert_match "controllers/copy_id_controller", css_select("script[type=importmap]").text
    get "/admin/pages/#{@home.id}/children/new"
    assert_equal "New Page", css_select("h1").text.strip
    get "/admin/layouts/new"
    assert_select "h1 .page_id", 0
  end

  test "a new page has none" do
    get "/admin/pages/#{@home.id}/children/new"
    assert_response :success
    assert_select ".direct_links", 0
  end

  test "a refused form keeps the saved page's links" do
    patch "/admin/pages/#{@contact.id}", params: { page: { title: "", slug: "elsewhere", breadcrumb: "Other" } }
    assert_response :unprocessable_entity
    assert_equal ["Contact", "/about/contact/"], row("site").last
  end

  test "the page tree's statuses are links" do
    get "/admin/pages"
    assert_select "#page_#{@home.id} td.status a[href='/']", "Published"
    get "/admin/pages/#{@home.id}/children?level=0", xhr: true
    # The rows alone, which need a table around them to be read.
    link = Nokogiri::HTML5.fragment("<table>#{response.body}</table>").at_css("#page_#{@about.id} td.status a")
    assert_equal ["Draft", "http://dev.example.com/about/"], [link.text, link["href"]]
    get "/admin/pages/#{@contact.id}/remove"
    assert_response :success
  end

  test "the dev address is the setting, or the one in use" do
    Radiant::Config["dev.host"] = "preview.example.net"
    get "/admin/pages/#{@about.id}/edit"
    assert_equal "http://preview.example.net/about/", row("site").last.last
    Radiant::Config["dev.host"] = nil
    host! "dev.example.org.nz"
    admin_sign_in("another")
    get "/admin/pages/#{@about.id}/edit"
    assert_equal "http://dev.example.org.nz/about/", row("site").last.last
  end

  test "without a dev address, unpublished pages aren't links to the site" do
    Radiant::Config["dev.host"] = nil
    get "/admin/pages/#{@contact.id}/edit"
    assert_equal [["Home", "/"], ["Contact", "/about/contact/"]], row("site")
    assert_select ".direct_links .title span[title=Draft]", "About <us>"
    assert_equal 3, row("admin").size
    get "/admin/pages/#{@home.id}/children?level=0", xhr: true
    status = Nokogiri::HTML5.fragment("<table>#{response.body}</table>").at_css("#page_#{@about.id} td.status")
    assert_equal ["Draft", 0], [status.text.strip, status.css("a").size]
  end

  test "pages a user can't edit aren't links to the admin" do
    editable = @contact.id
    Page.define_method(:editable_by_reader?) { |_reader| id == editable }
    reader = Module.new
    reader.const_set(:Reader, Class.new { def self.for_user(user) = user })
    Object.const_set(:RadiantReader, reader)
    admin_sign_in("branch", admin: false)
    get "/admin/pages/#{@contact.id}/edit"
    assert_equal [editable.to_s], row("admin").map(&:first)
    assert_equal 3, row("site").size
    assert_equal [@home, @about].map { [_1.id.to_s, _1.title] }, css_select(".direct_links .id span[data-action]").map { [_1.text, _1["title"]] }
  ensure
    Page.remove_method(:editable_by_reader?)
    Object.send(:remove_const, :RadiantReader)
  end
end
