# Copie la couverture d'un livre chez nous, pour que les visiteurs n'aient plus
# à la charger depuis Open Library ou Google Books.
class CacheCoverJob < ApplicationJob
  queue_as :default

  def perform(book_copy)
    if book_copy.cover_url.blank?
      book_copy.cover.purge
      return
    end

    image = CoverDownloader.call(book_copy.cover_url)
    book_copy.cover.attach(image.merge(filename: "couverture-#{book_copy.id}#{File.extname(image[:filename])}"))
  rescue CoverDownloader::Failed => e
    Rails.logger.info("[CacheCoverJob] livre #{book_copy.id} : #{e.message}")
    book_copy.cover.purge
  end
end
