module RadiantDirectLink
  module LinksHelper
    # The page on the site or, if it isn't published, on the site's dev
    # address, which shows pages whatever their status. Nil without one.
    def direct_link_url(page)
      return page.path if page.published?

      host = direct_link_dev_host
      "#{request.protocol}#{host}#{request.port_string}#{page.path}" if host
    end

    # What to give a link to a page in some text: Radius tags with its id, so
    # it still works when the page moves. The page permissions extension
    # keeps some users from adding tags, and r:find doesn't find a virtual
    # page, so those are given the address.
    def direct_link_address(page)
      return page.path if page.virtual? || !direct_link_tags?

      "<r:find id='#{page.id}'><r:path/></r:find>"
    end

    def direct_link_tags?
      current_user.admin? || current_user.designer? || !::Page.method_defined?(:editable_by_reader?)
    end

    # A link to the page there, or the text alone.
    def direct_link_to(text, page, **options)
      url = direct_link_url(page)
      url ? link_to(text, url, data: { turbo: false }, **options) : tag.span(text, **options)
    end

    # The page and those above it, from the home page down.
    def direct_link_trail(page)
      # As saved: a form that was refused can have another slug in it.
      page = ::Page.find(page.id) if page.changed?
      [page, *page.ancestors].reverse
    end

    # The page permissions extension keeps some users to their groups' pages.
    def direct_link_editable?(page)
      return true if current_user.admin? || current_user.designer? || !page.respond_to?(:editable_by_reader?)

      page.editable_by_reader?(RadiantReader::Reader.for_user(current_user))
    end

    # The page's id, as a link to its editor if the user can edit it. Its title
    # shows when it's pointed at, and a right click selects it to copy.
    def direct_link_id(page)
      options = { title: page.title, data: { action: "contextmenu->select-id#select" } }
      direct_link_editable?(page) ? link_to(page.id, edit_admin_page_path(page), **options) : tag.span(page.id, **options)
    end

    def direct_link_status(page) = t(page.status.name.downcase, default: page.status.name)

    private

    # The setting, or the address in use if that's a dev one, as Radiant
    # tells it.
    def direct_link_dev_host
      ::Radiant::Config["dev.host"].presence || (request.host if request.host.start_with?("dev."))
    end
  end
end
