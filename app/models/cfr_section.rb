# == Schema Information
#
# Table name: cfr_sections
#
#  id          :integer          not null, primary key
#  identifier  :string           not null
#  number      :string           not null
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  cfr_part_id :integer          not null
#
# Indexes
#
#  index_cfr_sections_on_cfr_part_id             (cfr_part_id)
#  index_cfr_sections_on_cfr_part_id_and_number  (cfr_part_id,number) UNIQUE
#  index_cfr_sections_on_identifier              (identifier)
#
# Foreign Keys
#
#  cfr_part_id  (cfr_part_id => cfr_parts.id)
#
class CfrSection < ApplicationRecord
  # Associations
  belongs_to :cfr_part
  has_many :section_versions, class_name: "CfrSectionVersion", dependent: :destroy
  has_one :current_version, -> { where(valid_to: nil) }, class_name: "CfrSectionVersion"

  # Validations
  validates :number, presence: true
  validates :identifier, presence: true
  validates :cfr_part_id, presence: true

  # Scopes
  scope :by_number, ->(number) { where(number: number) }
  scope :by_identifier, ->(identifier) { where(identifier: identifier) }

  # Get the current version
  def current_version
    section_versions.where(valid_to: nil).first
  end

  # Get version at a specific date
  def version_at(date)
    if section_versions.loaded?
      section_versions.find { |v| v.valid_from <= date && (v.valid_to.nil? || v.valid_to > date) }
    else
      section_versions
        .where("valid_from <= ?", date)
        .where("valid_to IS NULL OR valid_to > ?", date)
        .first
    end
  end
end
