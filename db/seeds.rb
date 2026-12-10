# Données de démonstration pour le développement : bin/rails db:seed
# Tous les comptes ont le mot de passe « motdepasse123 ».
return unless Rails.env.development?

password = "motdepasse123"

people = {
  camille: { first_name: "Camille", last_name: "Martin", city: "Lyon", zip_code: "69001" },
  bruno: { first_name: "Bruno", last_name: "Durand", city: "Lyon", zip_code: "69001" },
  olga: { first_name: "Olga", last_name: "Petit", city: "Villeurbanne", zip_code: "69100" }
}.to_h do |key, attrs|
  user = User.find_or_create_by!(email_address: "#{key}@example.com") do |u|
    u.assign_attributes(attrs.merge(password:))
  end
  [ key, user ]
end

books = {
  camille: [
    [ "Le Comte de Monte-Cristo", "Alexandre Dumas", "Roman" ],
    [ "Fondation", "Isaac Asimov", "Science-fiction & fantasy", "9780553293357" ]
  ],
  bruno: [
    [ "Germinal", "Émile Zola", "Roman", "9782253004226" ],
    [ "Astérix le Gaulois", "René Goscinny", "BD & manga", "9782012101333" ],
    [ "Sapiens", "Yuval Noah Harari", "Essai", "9780062316097" ]
  ],
  olga: [
    [ "L'Étranger", "Albert Camus", "Roman", "9782070360024" ],
    [ "Dune", "Frank Herbert", "Science-fiction & fantasy", "9780441172719" ],
    [ "Le Petit Prince", "Antoine de Saint-Exupéry", "Jeunesse", "9782070612758" ]
  ]
}

books.each do |key, list|
  list.each do |title, author, category, isbn|
    book = people[key].book_copies.find_or_initialize_by(title:)
    book.author ||= author
    book.category ||= category
    # Couvertures d'Open Library, pour que le catalogue de développement ait de l'allure.
    book.cover_url ||= "https://covers.openlibrary.org/b/isbn/#{isbn}-L.jpg" if isbn
    book.isbn ||= isbn
    book.save!
  end
end

germinal = BookCopy.find_by!(title: "Germinal")
dune = BookCopy.find_by!(title: "Dune")
unless Borrow.exists?
  germinal.borrows.create!(borrower: people[:camille], start_date: Date.current, end_date: 3.weeks.from_now.to_date,
                           message: "Je l'ai jamais lu, je te le rends vite !")
  dune.borrows.create!(borrower: people[:camille], start_date: Date.current, end_date: 2.weeks.from_now.to_date).accept!
  people[:bruno].borrows.create!(book_copy: BookCopy.find_by!(title: "Fondation"), start_date: Date.current + 2,
                                 end_date: Date.current + 20, message: "Super choix !")
end

puts "Seeds : #{User.count} utilisateurs, #{BookCopy.count} livres, #{Borrow.count} emprunts."
