module RadiantDirectLink
  module LinksHelper
    # The page on the site or, if it isn't published, on the site's dev
    # address, which shows pages whatever their status.
    def direct_link_url(page)
      page.published? ? page.path : "#{request.protocol}#{direct_link_dev_host}#{request.port_string}#{page.path}"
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

    def direct_link_status(page) = t(page.status.name.downcase, default: page.status.name)

    private

    def direct_link_dev_host
      host = request.host.delete_prefix("www.")
      ::Radiant::Config["dev.host"].presence || (host.start_with?("dev.") ? host : "dev.#{host}")
    end
  end
end
