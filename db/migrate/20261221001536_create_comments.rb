class CreateComments < ActiveRecord::Migration[8.1]
  def change
    create_table :comments do |t|
      t.references :event, null: false, foreign_key: true
      t.references :member, null: false, foreign_key: { to_table: :players }
      t.text :body, null: false

      t.timestamps
    end
  end
end
