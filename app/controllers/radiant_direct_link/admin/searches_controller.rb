module RadiantDirectLink
  module Admin
    # Finding a page, from the box above the page list. For everybody who can
    # log in, as the page list is. Somebody kept to their groups' pages sees
    # the others' titles here too, but isn't told what's in their text.
    class SearchesController < ::ApplicationController
      helper LinksHelper

      def show
        @finder = Finder.new(params[:q], words: params[:words] == "1") { helpers.direct_link_editable?(_1) }
        redirect_to admin_pages_path if @finder.blank?
      end
    end
  end
end
