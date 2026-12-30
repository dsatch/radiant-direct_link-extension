module RadiantDirectLink
  # Finds pages by part of a title or address, by a page's id, or by an address
  # copied from the browser. Every word has to be there, in any order. Capitals
  # and accents make no difference, so "totara" finds "Tōtara".
  #
  # It can look in the pages' text as well. The best match comes first.
  class Finder
    MOST = 50
    LONGEST = 200

    Found = Struct.new(:page, :excerpt)
    Row = Struct.new(:id, :parent_id, :slug, :title, :breadcrumb)

    attr_reader :query

    # The block says whether somebody may see that a page's text matched.
    def initialize(query, words: false, &readable)
      @query, @words, @readable = query.to_s.squish.first(LONGEST), words, readable || ->(_) { true }
      # An address, without the site's name or what comes after the page.
      @wanted = fold(@query.sub(%r{\Ahttps?://[^/]*/?}i, "/").sub(%r{(?<=/)[?#].*\z}, ""))
      @tokens = @wanted.split
    end

    def blank? = @tokens.empty?
    def more? = results && @more

    def results
      @results ||= blank? ? [] : first_ones(by_name.map { Found.new(_1) }.lazy + (@words ? by_text : []))
    end

    private

    # Without stylesheets and scripts, which the page list leaves out too.
    def first_ones(found)
      list = found.map { |item| item.page.is_a?(::Page) ? item : Found.new(::Page.find_by(id: item.page.id), item.excerpt) }
                  .reject { _1.page.nil? || _1.page.try(:sheet?) }.first(MOST + 1)
      @more = list.size > MOST
      list.first(MOST)
    end

    def rows = @rows ||= ::Page.pluck(*Row.members).to_h { |values| [values.first, Row.new(*values)] }

    def by_name
      @by_name ||= rows.values.filter_map { |row| (rank = rank(row)) && [rank, fold(row.title), row.id, row] }
                       .sort_by { _1.first(3) }.map(&:last)
    end

    # How good a match it is, the best being 0, or nil if it isn't one.
    def rank(row)
      path = fold(path(row))
      return 0 if @wanted == row.id.to_s || @wanted.start_with?("/") && path == "#{@wanted.chomp('/')}/"
      return if @wanted == "/" # only the home page

      title = fold(row.title)
      return unless @tokens.all? { "#{title} #{fold(row.breadcrumb)} #{path}".include?(_1) }
      return 1 if title == @wanted
      return 2 if title.start_with?(@wanted)
      return 3 if @tokens.all? { title.match?(/\b#{Regexp.escape(_1)}/) }

      @tokens.all? { title.include?(_1) } ? 4 : 5
    end

    def path(row)
      steps = []
      while row && steps.size < 100 # in case two pages are below each other
        steps.unshift(row.slug)
        row = rows[row.parent_id]
      end
      "/#{steps.join('/')}/".squeeze("/")
    end

    # The rest of the pages, by their text.
    def by_text
      others = rows.keys - by_name.map(&:id)
      texts = others.each_slice(500).flat_map { ::PagePart.where(page_id: _1).order(:id).pluck(:page_id, :content) }.group_by(&:first)
      found = texts.filter_map do |id, parts|
        text = plain(parts.map(&:last).join(" "))
        folded = fold(text)
        [rows[id], text, folded.index(@tokens.first)] if @tokens.all? { folded.include?(_1) }
      end
      found.sort_by { |row, *| [fold(row.title), row.id] }.lazy.filter_map do |row, text, place|
        page = ::Page.find_by(id: row.id)
        Found.new(page, excerpt(text, place)) if page && @readable.call(page)
      end
    end

    # As it's read, apart from Radius tags, which can be worth finding.
    def plain(html)
      html = html.gsub(%r{<(script|style)\b.*?</\1>}mi, " ").gsub(%r{<(?!/?r:)[^>]*>}, " ")
      Nokogiri::HTML4.fragment(html.gsub("<", "&lt;")).text.tr("\u00a0", " ").squish.unicode_normalize(:nfc)
    end

    def excerpt(text, place)
      from = [place - 60, 0].max
      "#{'…' if from.positive?}#{text[from, 180].strip}#{'…' if from + 180 < text.size}"
    end

    def fold(text)
      text = text.to_s
      text.ascii_only? ? text.downcase : text.unicode_normalize(:nfd).gsub(/\p{Mn}/, "").downcase
    end
  end
end
