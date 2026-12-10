module BookLookup
  module OpenLibrary
    ENDPOINT = "https://openlibrary.org/api/books".freeze

    def self.find(isbn)
      params = { bibkeys: "ISBN:#{isbn}", format: "json", jscmd: "data" }
      info = BookLookup.http_get_json("#{ENDPOINT}?#{URI.encode_www_form(params)}")["ISBN:#{isbn}"]
      return if info.blank? || info["title"].blank?

      Result.new(
        isbn:,
        title: [ info["title"], info["subtitle"] ].compact_blank.join(" : "),
        author: Array(info["authors"]).filter_map { it["name"] }.join(", ").presence,
        description: BookLookup.clean_text(Array(info["excerpts"]).first&.dig("text")),
        category: BookLookup.category_for(Array(info["subjects"]).filter_map { it["name"] }),
        cover_url: info.dig("cover", "medium") || info.dig("cover", "large"),
        source: "Open Library"
      )
    end
  end
end
