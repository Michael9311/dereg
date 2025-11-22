# == Schema Information
#
# Table name: cfr_parts
#
#  id             :integer          not null, primary key
#  number         :string           not null
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#  cfr_chapter_id :integer          not null
#
# Indexes
#
#  index_cfr_parts_on_cfr_chapter_id             (cfr_chapter_id)
#  index_cfr_parts_on_cfr_chapter_id_and_number  (cfr_chapter_id,number) UNIQUE
#
# Foreign Keys
#
#  cfr_chapter_id  (cfr_chapter_id => cfr_chapters.id)
#
class CfrPart < ApplicationRecord
  # Associations
  belongs_to :cfr_chapter
  has_many :part_versions, class_name: "CfrPartVersion", dependent: :destroy
  has_many :sections, class_name: "CfrSection", dependent: :destroy
  has_many :appendixes, class_name: "CfrAppendix", dependent: :destroy

  # Validations
  validates :number, presence: true
  validates :cfr_chapter_id, presence: true

  # Scopes
  scope :by_number, ->(number) { where(number: number) }

  # Get the current version
  def current_version
    part_versions.where(valid_to: nil).first
  end

  # Get version at a specific date
  def version_at(date)
    if part_versions.loaded?
      part_versions.find { |v| v.valid_from <= date && (v.valid_to.nil? || v.valid_to > date) }
    else
      part_versions
        .where("valid_from <= ?", date)
        .where("valid_to IS NULL OR valid_to > ?", date)
        .first
    end
  end
end
