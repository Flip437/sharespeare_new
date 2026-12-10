module BookLookup
  module GoogleBooks
    ENDPOINT = "https://www.googleapis.com/books/v1/volumes".freeze

    def self.find(isbn)
      params = { q: "isbn:#{isbn}", maxResults: 1, key: api_key }.compact
      data = BookLookup.http_get_json("#{ENDPOINT}?#{URI.encode_www_form(params)}")
      info = data.dig("items", 0, "volumeInfo")
      return if info.blank? || info["title"].blank?

      Result.new(
        isbn:,
        title: [ info["title"], info["subtitle"] ].compact_blank.join(" : "),
        author: Array(info["authors"]).join(", ").presence,
        description: BookLookup.clean_text(info["description"]),
        category: BookLookup.category_for(info["categories"]),
        cover_url: cover_url(info["imageLinks"]),
        source: "Google Books"
      )
    end

    def self.api_key
      Rails.application.credentials.dig(:google_books, :api_key) || ENV["GOOGLE_BOOKS_API_KEY"].presence
    end

    def self.cover_url(links)
      url = links&.values_at("thumbnail", "smallThumbnail")&.compact&.first
      url&.sub(/\Ahttp:/, "https:")&.sub("&edge=curl", "")
    end
  end
end
