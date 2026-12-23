require_relative "lib/radiant_direct_link/version"

Gem::Specification.new do |spec|
  spec.name        = "radiant_direct_link"
  spec.version     = RadiantDirectLink::VERSION
  spec.authors     = [ "Arthur Gunn", "Dean Satchell" ]
  spec.homepage    = "https://github.com/dsatch/radiant-direct_link-extension"
  spec.summary     = "Links from Radiant's page admin to the site's pages"
  spec.description = "Radiant CMS extension with links from the page tree and the page editor to the page on the site, and breadcrumbs to the pages above it."

  spec.required_ruby_version = ">= 3.3"

  spec.metadata["homepage_uri"]    = spec.homepage
  spec.metadata["source_code_uri"] = spec.homepage

  spec.add_dependency "radiant"

  spec.files = Dir.chdir(File.expand_path(__dir__)) do
    Dir["{app,config,db}/**/*", "lib/**/*", "README.md"]
  end
end
