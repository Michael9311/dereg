# == Schema Information
#
# Table name: cfr_chapter_versions
#
#  id             :integer          not null, primary key
#  name           :string
#  valid_from     :date             not null
#  valid_to       :date
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#  cfr_chapter_id :integer          not null
#  snapshot_id    :integer          not null
#
# Indexes
#
#  idx_on_cfr_chapter_id_valid_from_valid_to_a244d2d327  (cfr_chapter_id,valid_from,valid_to)
#  index_cfr_chapter_versions_on_cfr_chapter_id          (cfr_chapter_id)
#  index_cfr_chapter_versions_on_snapshot_id             (snapshot_id)
#  index_cfr_chapter_versions_on_valid_from              (valid_from)
#  index_cfr_chapter_versions_on_valid_to                (valid_to)
#
# Foreign Keys
#
#  cfr_chapter_id  (cfr_chapter_id => cfr_chapters.id)
#  snapshot_id     (snapshot_id => snapshots.id)
#
class CfrChapterVersion < ApplicationRecord
  # Associations
  belongs_to :cfr_chapter
  belongs_to :snapshot

  # Validations
  validates :valid_from, presence: true

  # Scopes
  scope :valid_on, ->(date) {
    where("valid_from <= ?", date)
      .where("valid_to IS NULL OR valid_to > ?", date)
  }

  scope :current, -> { where(valid_to: nil) }

  # Check if this version is current
  def current?
    valid_to.nil?
  end

  # Check if this version was active on a specific date
  def active_on?(date)
    valid_from <= date && (valid_to.nil? || valid_to > date)
  end
end
