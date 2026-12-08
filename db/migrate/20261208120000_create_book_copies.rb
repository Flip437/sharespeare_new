class CreateBookCopies < ActiveRecord::Migration[8.1]
  def change
    create_table :book_copies do |t|
      t.references :owner, null: false, foreign_key: { to_table: :users }
      t.string :title, null: false
      t.string :author, null: false
      t.text :description
      t.string :isbn
      t.string :category
      t.string :cover_url
      t.string :status, null: false, default: "available"

      t.timestamps
    end
    add_index :book_copies, :status
  end
end
