class CreateBorrows < ActiveRecord::Migration[8.1]
  def change
    create_table :borrows do |t|
      t.references :book_copy, null: false, foreign_key: true
      t.references :borrower, null: false, foreign_key: { to_table: :users }
      t.date :start_date, null: false
      t.date :end_date, null: false
      t.text :message
      t.string :status, null: false, default: "pending"

      t.timestamps
    end
    add_index :borrows, :status
    # Un exemplaire ne peut être prêté qu'à une seule personne à la fois.
    add_index :borrows, :book_copy_id, unique: true, where: "status = 'accepted'",
              name: "index_borrows_one_accepted_per_book_copy"
  end
end
