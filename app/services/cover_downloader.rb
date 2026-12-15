require "net/http"
require "resolv"
require "ipaddr"

# Télécharge l'image d'une couverture pour la stocker chez nous.
#
#   CoverDownloader.call("https://covers.openlibrary.org/b/isbn/…-L.jpg")
#   # => { io: StringIO, content_type: "image/jpeg", filename: "cover.jpg" }
#
# L'adresse peut être saisie par un lecteur : on n'accepte que du HTTPS vers
# des adresses publiques (jamais le réseau interne du serveur), avec une taille
# et des types d'images limités.
class CoverDownloader
  class Failed < StandardError; end

  MAX_SIZE = 5.megabytes
  MIN_SIZE = 1.kilobyte # en dessous : l'image vide qu'Open Library renvoie quand il n'a pas de couverture
  MAX_REDIRECTS = 3
  TYPES = { "image/jpeg" => "jpg", "image/png" => "png", "image/webp" => "webp", "image/gif" => "gif" }.freeze

  def self.call(url) = new.call(url)

  def call(url, redirects_left = MAX_REDIRECTS)
    uri = parse(url)
    ip = public_address_for(uri.host)

    Net::HTTP.start(uri.host, uri.port, ipaddr: ip, use_ssl: true, open_timeout: 3, read_timeout: 8) do |http|
      request = Net::HTTP::Get.new(uri, "User-Agent" => "Sharespeare", "Accept" => "image/*")
      http.request(request) do |response|
        case response
        when Net::HTTPRedirection
          raise Failed, "trop de redirections" if redirects_left.zero?

          return call(URI.join(uri, response["location"]).to_s, redirects_left - 1)
        when Net::HTTPSuccess
          return image_from(read_limited(response))
        else
          raise Failed, "HTTP #{response.code}"
        end
      end
    end
  rescue Timeout::Error, SocketError, SystemCallError, OpenSSL::SSL::SSLError, Net::HTTPBadResponse, URI::Error => e
    raise Failed, e.message
  end

  private

  def parse(url)
    uri = URI(url.to_s.strip)
    raise Failed, "adresse non HTTPS" unless uri.is_a?(URI::HTTPS) && uri.host.present?

    uri
  end

  # Résout le nom une seule fois et se connecte à cette adresse-là : un nom qui
  # pointerait vers 127.0.0.1 ou 10.x ne peut donc pas atteindre le serveur.
  def public_address_for(host)
    addresses = Resolv.getaddresses(host).map { |address| IPAddr.new(address) }
    raise Failed, "nom introuvable" if addresses.empty?
    raise Failed, "adresse non publique" if addresses.any? { |ip| private?(ip) }

    addresses.first.to_s
  end

  def private?(ip)
    return private?(ip.native) if ip.ipv4_mapped?

    ip.private? || ip.loopback? || ip.link_local? || ip.to_i.zero? ||
      (ip.ipv4? && IPAddr.new("100.64.0.0/10").include?(ip))
  end

  def read_limited(response)
    body = +""
    response.read_body do |chunk|
      body << chunk
      raise Failed, "image trop lourde" if body.bytesize > MAX_SIZE
    end
    body
  end

  def image_from(body)
    raise Failed, "image vide" if body.bytesize < MIN_SIZE

    content_type = Marcel::MimeType.for(StringIO.new(body))
    extension = TYPES[content_type] or raise Failed, "pas une image (#{content_type})"

    { io: StringIO.new(body), content_type:, filename: "cover.#{extension}" }
  end
end
