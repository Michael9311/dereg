class AddGrowthRatesToAgencies < ActiveRecord::Migration[8.0]
  def change
    add_column :agencies, :word_count_growth_1_year, :decimal, precision: 5, scale: 2
    add_column :agencies, :word_count_growth_5_year, :decimal, precision: 5, scale: 2
    add_index :agencies, :word_count_growth_1_year
    add_index :agencies, :word_count_growth_5_year
  end
end
