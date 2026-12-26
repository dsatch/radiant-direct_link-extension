require "radiant/extension"

module RadiantDirectLink
  class Engine < Rails::Engine
    include Radiant::Extension

    extension_name "Direct Link"
    description    "Links from the page tree and the page editor to the page on the site."
    version        RadiantDirectLink::VERSION
    url            "https://github.com/dsatch/radiant-direct_link-extension"

    VIEWS = "radiant_direct_link/admin/pages".freeze

    initializer "radiant_direct_link.assets" do |app|
      app.config.assets.paths << root.join("app/javascript")
    end

    initializer "radiant_direct_link.importmap", before: "importmap" do |app|
      app.config.importmap.paths << root.join("config/importmap.rb")
      app.config.importmap.cache_sweepers << root.join("app/javascript")
    end

    # The heading's page id needs nothing here: Radiant uses a partial of a
    # region's name, admin/pages/_edit_header, in place of its own.
    config.to_prepare do
      ::Admin::PagesController.helper(LinksHelper)
      RadiantDirectLink::Engine.add_admin_regions
    end

    def self.add_admin_regions(admin = ::Radiant::AdminUI.instance)
      node = admin.page.index.node
      column = node.index("status_column")
      node[column] = "#{VIEWS}/status_column" if column
      main = admin.page.edit.main
      main.insert((main.index("edit_header") || -1) + 1, "#{VIEWS}/breadcrumbs") unless main.include?("#{VIEWS}/breadcrumbs")
    end
  end
end
