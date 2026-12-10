class CreateBookmarksAndRatings < ActiveRecord::Migration[8.1]
  def change
    create_table :bookmarks do |t|
      t.references :user, null: false, foreign_key: true
      t.references :book_copy, null: false, foreign_key: true
      t.timestamps
    end
    add_index :bookmarks, %i[user_id book_copy_id], unique: true

    create_table :ratings do |t|
      t.references :user, null: false, foreign_key: true
      t.references :book_copy, null: false, foreign_key: true
      t.integer :score, null: false
      t.timestamps
    end
    add_index :ratings, %i[user_id book_copy_id], unique: true
    add_check_constraint :ratings, "score BETWEEN 1 AND 5", name: "ratings_score_range"

    # Moyenne et nombre de notes gardés sur le livre, pour l'afficher dans les listes sans requête de plus.
    add_column :book_copies, :ratings_count, :integer, null: false, default: 0
    add_column :book_copies, :ratings_average, :decimal, precision: 3, scale: 2
  end
end
