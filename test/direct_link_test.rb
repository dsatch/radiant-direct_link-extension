require "test_helper"

class DirectLinkTest < ActionDispatch::IntegrationTest
  include TestPages

  setup do
    @home = page("Home", slug: "/")
    @about = page("About <us>", parent: @home, slug: "about", status: 1)
    @contact = page("Contact", parent: @about)
    admin_sign_in
  end

  teardown { Radiant::Config["dev.host"] = nil }

  # Each link's text and address in a row of the editor.
  def row(name) = css_select(".direct_links .#{name}_links a").map { [_1.text, _1["href"]] }

  test "the editor's two rows of breadcrumbs" do
    get "/admin/pages/#{@contact.id}/edit"
    assert_response :success
    assert_equal [["Home", "/"], ["About <us>", "http://dev.example.com/about/"], ["Contact", "/about/contact/"]], row("site")
    assert_equal [@home, @about, @contact].map { [_1.breadcrumb, "/admin/pages/#{_1.id}/edit"] }, row("admin")
    assert_equal %w[Published Draft Published], css_select(".site_links a").map { _1["title"] }
    assert_match(/Home\s*>>\s*About <us>\s*>>\s*Contact/, css_select(".admin_links").text)
    assert_select "h1 + .direct_links"
    assert_select "head style", /direct_links/
    assert_no_match(/\.direct_links/, css_select("body").text)
    get "/admin/pages/#{@home.id}/edit"
    assert_equal [["Home", "/"]], row("site")
  end

  test "asks before leaving unsaved changes" do
    get "/admin/pages/#{@contact.id}/edit"
    assert_select "form#edit_page .buttons a", 1, "only Cancel, which doesn't ask"
    assert_select "[data-controller=unsaved-changes][data-unsaved-changes-form-value=edit_page][data-unsaved-changes-unsaved-value=false]", 1 do |found|
      assert_match(/unsaved changes/, found.first["data-unsaved-changes-message-value"])
    end
    get JSON.parse(css_select("script[type=importmap]").text)["imports"]["controllers/unsaved_changes_controller"]
    assert_response :success
    assert_match(/beforeunload/, response.body)
    patch "/admin/pages/#{@contact.id}", params: { page: { title: "" } }
    assert_select "[data-unsaved-changes-unsaved-value=true]"
    get "/admin/pages/#{@home.id}/children/new"
    assert_select "form#new_page"
    assert_select "[data-unsaved-changes-form-value=new_page]"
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

  test "the dev address" do
    link = -> { get "/admin/pages/#{@about.id}/edit"; row("site").last.last }
    Radiant::Config["dev.host"] = "preview.example.net"
    assert_equal "http://preview.example.net/about/", link.call
    Radiant::Config["dev.host"] = nil
    { "www.example.org.nz" => "http://dev.example.org.nz/about/", "dev.example.org.nz" => "http://dev.example.org.nz/about/",
      "localhost:3000" => "http://dev.localhost:3000/about/" }.each do |host, address|
      host! host
      admin_sign_in(host.tr(".:", ""))
      assert_equal address, link.call, host
    end
  end

  test "pages a user can't edit aren't links to the admin" do
    editable = @contact.id
    Page.define_method(:editable_by_reader?) { |_reader| id == editable }
    reader = Module.new
    reader.const_set(:Reader, Class.new { def self.for_user(user) = user })
    Object.const_set(:RadiantReader, reader)
    admin_sign_in("branch", admin: false)
    get "/admin/pages/#{@contact.id}/edit"
    assert_equal ["Contact"], row("admin").map(&:first)
    assert_equal 3, row("site").size
    assert_match(/Home\s*>>\s*About/, css_select(".admin_links").text)
  ensure
    Page.remove_method(:editable_by_reader?)
    Object.send(:remove_const, :RadiantReader)
  end
end
