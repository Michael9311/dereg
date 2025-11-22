# == Schema Information
#
# Table name: cfr_chapters
#
#  id           :integer          not null, primary key
#  number       :string           not null
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  cfr_title_id :integer          not null
#
# Indexes
#
#  index_cfr_chapters_on_cfr_title_id             (cfr_title_id)
#  index_cfr_chapters_on_cfr_title_id_and_number  (cfr_title_id,number) UNIQUE
#
# Foreign Keys
#
#  cfr_title_id  (cfr_title_id => cfr_titles.id)
#
class CfrChapter < ApplicationRecord
  # Associations
  belongs_to :cfr_title
  has_many :chapter_versions, class_name: "CfrChapterVersion", dependent: :destroy
  has_many :parts, class_name: "CfrPart", dependent: :destroy
  has_many :agency_chapter_mappings, dependent: :destroy
  has_many :agencies, through: :agency_chapter_mappings

  # Validations
  validates :number, presence: true
  validates :cfr_title_id, presence: true

  # Scopes
  scope :by_number, ->(number) { where(number: number) }

  # Get the current version
  def current_version
    chapter_versions.where(valid_to: nil).first
  end

  # Get version at a specific date
  def version_at(date)
    if chapter_versions.loaded?
      chapter_versions.find { |v| v.valid_from <= date && (v.valid_to.nil? || v.valid_to > date) }
    else
      chapter_versions
        .where("valid_from <= ?", date)
        .where("valid_to IS NULL OR valid_to > ?", date)
        .first
    end
  end
end
