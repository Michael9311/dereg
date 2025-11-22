# == Schema Information
#
# Table name: cfr_titles
#
#  id         :integer          not null, primary key
#  name       :string
#  number     :string           not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
# Indexes
#
#  index_cfr_titles_on_number  (number) UNIQUE
#
class CfrTitle < ApplicationRecord
  # Associations
  has_many :title_versions, class_name: "CfrTitleVersion", dependent: :destroy
  has_many :chapters, class_name: "CfrChapter", dependent: :destroy

  # Validations
  validates :number, presence: true, uniqueness: true

  # Scopes
  scope :by_number, ->(number) { where(number: number) }

  # Get the current version
  def current_version
    title_versions.where(valid_to: nil).first
  end

  # Get version at a specific date
  def version_at(date)
    title_versions
      .where("valid_from <= ?", date)
      .where("valid_to IS NULL OR valid_to > ?", date)
      .first
  end
end
