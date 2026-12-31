module RadiantDirectLink
  module Admin
    # Finding a page, from the box above the page list. For everybody who can
    # log in, as the page list is. Somebody kept to their groups' pages sees
    # the others' titles here too, but isn't told what's in their text.
    #
    # As JSON it's for an editor's link button, such as CKEditor's.
    class SearchesController < ::ApplicationController
      helper LinksHelper

      def show
        @finder = Finder.new(params[:q], words: params[:words] == "1") { helpers.direct_link_editable?(_1) }
        respond_to do |format|
          format.html { redirect_to admin_pages_path if @finder.blank? }
          format.json { render json: { pages: @finder.results.map { found(_1.page) } } }
        end
      end

      private

      def found(page)
        { id: page.id, title: page.title, path: page.path, href: helpers.direct_link_address(page),
          parts: page.parts.map(&:name),
          status: (helpers.direct_link_status(page) unless page.published?) }.compact
      end
    end
  end
end
