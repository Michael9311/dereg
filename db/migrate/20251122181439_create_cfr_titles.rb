class CreateCfrTitles < ActiveRecord::Migration[8.0]
  def change
    create_table :cfr_titles do |t|
      t.string :number, null: false
      t.string :name

      t.timestamps
    end

    add_index :cfr_titles, :number, unique: true
  end
end
