class CreateAgencies < ActiveRecord::Migration[8.0]
  def change
    create_table :agencies do |t|
      t.string :slug, null: false
      t.string :name, null: false
      t.string :short_name
      t.string :display_name
      t.string :sortable_name
      t.references :parent_agency, foreign_key: { to_table: :agencies }

      t.timestamps
    end
    add_index :agencies, :slug, unique: true
  end
end
