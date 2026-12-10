require "net/http"

# Retrouve les informations d'un livre à partir de son ISBN.
#
# Interroge Google Books, puis Open Library si Google ne trouve rien ou ne
# répond pas (quota dépassé sans clé d'API, panne…). Renvoie un
# BookLookup::Result, ou nil si aucun service n'a trouvé le livre.
#
# Clé Google Books optionnelle, conseillée en production :
#   bin/rails credentials:edit  →  google_books: { api_key: ... }
#   ou la variable d'environnement GOOGLE_BOOKS_API_KEY
module BookLookup
  Result = Data.define(:isbn, :title, :author, :description, :category, :cover_url, :source) do
    def to_book_copy_attributes
      { isbn:, title:, author:, description:, category:, cover_url: }.compact_blank
    end
  end

  class Unavailable < StandardError; end

  PROVIDERS = [ GoogleBooks, OpenLibrary ].freeze

  # Lève Unavailable si aucun service n'a pu être interrogé.
  def self.find(isbn)
    isbn = isbn.to_s.gsub(/[\s.-]/, "").upcase
    return nil unless isbn.match?(/\A(\d{9}[\dX]|\d{13})\z/)

    Rails.cache.fetch("book_lookup/v2/#{isbn}", expires_in: 1.week, skip_nil: true) { query_providers(isbn) }
  end

  def self.query_providers(isbn)
    failures = 0
    PROVIDERS.each do |provider|
      result = provider.find(isbn)
      return result if result
    rescue Unavailable => e
      failures += 1
      Rails.logger.warn("[BookLookup] #{provider.name} indisponible : #{e.message}")
    end
    raise Unavailable, "aucun service n'a répondu" if failures == PROVIDERS.size

    nil
  end

  # Associe les catégories des services (en anglais le plus souvent) à celles de Sharespeare.
  CATEGORY_RULES = [
    [ /juvenile|children|jeunesse|enfant/i, "Jeunesse" ],
    [ /comic|graphic novel|manga|bande dessin/i, "BD & manga" ],
    [ /science.?fiction|sci-fi|fantasy|fantastique/i, "Science-fiction & fantasy" ],
    [ /mystery|thriller|detective|crime|polic/i, "Policier & thriller" ],
    [ /biograph|autobiograph|memoir/i, "Biographie" ],
    [ /poetry|poésie|drama|théâtre|theater|theatre/i, "Poésie & théâtre" ],
    [ /cook|cuisine|recette/i, "Cuisine" ],
    [ /travel|voyage/i, "Voyage" ],
    [ /self-help|développement personnel|personal growth/i, "Développement personnel" ],
    [ /history|histoire/i, "Histoire" ],
    [ /\bart\b|arts|photograph|painting|peinture/i, "Art" ],
    [ /science|mathemat|physique|nature/i, "Sciences" ],
    [ /fiction|novel|roman/i, "Roman" ],
    [ /philosoph|essay|essai|political|social/i, "Essai" ]
  ].freeze

  # Catégories génériques : presque tout livre a un sujet « Fiction » ou « Novel ».
  GENERIC_CATEGORIES = [ "Roman", "Essai" ].freeze

  # Les services renvoient souvent beaucoup de sujets, parfois incohérents.
  # Chaque sujet vote pour la première règle qui lui correspond (les règles vont
  # du plus précis au plus général : « Science fiction » compte pour la SF, pas
  # pour « Roman »). Les votes génériques comptent moitié, et la catégorie qui
  # recueille le plus de voix l'emporte.
  def self.category_for(labels)
    votes = Array(labels).flat_map { it.to_s.split(%r{\s*/\s*}) }.filter_map do |label|
      CATEGORY_RULES.index { |pattern, _| label.match?(pattern) }
    end
    return if votes.empty?

    scores = votes.tally.to_h do |rule_index, count|
      weight = GENERIC_CATEGORIES.include?(CATEGORY_RULES[rule_index].last) ? 0.5 : 1
      [ rule_index, count * weight ]
    end
    winner = scores.max_by { |rule_index, score| [ score, -rule_index ] }.first
    CATEGORY_RULES[winner].last
  end

  def self.http_get_json(url, headers = {})
    uri = URI(url)
    response = Net::HTTP.start(uri.host, uri.port, use_ssl: true, open_timeout: 3, read_timeout: 5) do |http|
      request = Net::HTTP::Get.new(uri)
      request["User-Agent"] = "Sharespeare"
      headers.each { |k, v| request[k] = v }
      http.request(request)
    end
    raise Unavailable, "HTTP #{response.code}" unless response.is_a?(Net::HTTPSuccess)

    JSON.parse(response.body)
  rescue Timeout::Error, SocketError, SystemCallError, OpenSSL::SSL::SSLError, JSON::ParserError, Net::HTTPBadResponse => e
    raise Unavailable, e.message
  end

  def self.clean_text(text, limit: 1000)
    return if text.blank?

    Nokogiri::HTML5.fragment(text).text.squish.truncate(limit, separator: " ")
  end
end
