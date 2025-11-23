class CreateTopics < ActiveRecord::Migration[8.0]
  def change
    create_table :topics do |t|
      t.string :name
      t.string :slug
      t.text :description
      t.text :keyword_pattern

      t.timestamps
    end
    add_index :topics, :slug, unique: true
  end
end
