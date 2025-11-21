class CreateTitles < ActiveRecord::Migration[8.0]
  def change
    create_table :titles do |t|
      t.integer :number, null: false
      t.string :name
      t.date :latest_amended_on
      t.date :latest_issue_date
      t.date :up_to_date_as_of
      t.boolean :reserved, default: false

      t.timestamps
    end

    add_index :titles, :number, unique: true
  end
end
