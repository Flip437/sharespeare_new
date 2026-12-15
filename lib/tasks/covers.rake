namespace :covers do
  desc "Copie chez nous les couvertures pas encore stockées (livres ajoutés avant le stockage local)"
  task cache: :environment do
    books = BookCopy.where.not(cover_url: [ nil, "" ]).where.missing(:cover_attachment)
    puts "#{books.count} couverture(s) à copier…"
    books.find_each do |book|
      CacheCoverJob.perform_now(book)
      puts "  #{book.cover.attached? ? '✓' : '✗'} #{book.title}"
    end
  end
end
