# == Schema Information
#
# Table name: titles
#
#  id                :integer          not null, primary key
#  latest_amended_on :date
#  latest_issue_date :date
#  name              :string
#  number            :integer          not null
#  reserved          :boolean          default(FALSE)
#  up_to_date_as_of  :date
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#
# Indexes
#
#  index_titles_on_number  (number) UNIQUE
#
class Title < ApplicationRecord
  validates :number, presence: true, uniqueness: true, numericality: { only_integer: true, greater_than: 0, less_than_or_equal_to: 50 }
  validates :name, presence: true
end
