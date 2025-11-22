# == Schema Information
#
# Table name: cfr_appendixes
#
#  id          :integer          not null, primary key
#  letter      :string           not null
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  cfr_part_id :integer          not null
#
# Indexes
#
#  index_cfr_appendixes_on_cfr_part_id             (cfr_part_id)
#  index_cfr_appendixes_on_cfr_part_id_and_letter  (cfr_part_id,letter) UNIQUE
#
# Foreign Keys
#
#  cfr_part_id  (cfr_part_id => cfr_parts.id)
#
class CfrAppendix < ApplicationRecord
  # Associations
  belongs_to :cfr_part
  has_many :appendix_versions, class_name: "CfrAppendixVersion", dependent: :destroy

  # Validations
  validates :letter, presence: true
  validates :cfr_part_id, presence: true

  # Scopes
  scope :by_letter, ->(letter) { where(letter: letter) }

  # Get the current version
  def current_version
    appendix_versions.where(valid_to: nil).first
  end

  # Get version at a specific date
  def version_at(date)
    if appendix_versions.loaded?
      appendix_versions.find { |v| v.valid_from <= date && (v.valid_to.nil? || v.valid_to > date) }
    else
      appendix_versions
        .where("valid_from <= ?", date)
        .where("valid_to IS NULL OR valid_to > ?", date)
        .first
    end
  end
end
