# == Schema Information
#
# Table name: cfr_title_versions
#
#  id           :integer          not null, primary key
#  name         :string
#  valid_from   :date             not null
#  valid_to     :date
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  cfr_title_id :integer          not null
#  snapshot_id  :integer          not null
#
# Indexes
#
#  idx_on_cfr_title_id_valid_from_valid_to_74c9725ee0  (cfr_title_id,valid_from,valid_to)
#  index_cfr_title_versions_on_cfr_title_id            (cfr_title_id)
#  index_cfr_title_versions_on_snapshot_id             (snapshot_id)
#  index_cfr_title_versions_on_valid_from              (valid_from)
#  index_cfr_title_versions_on_valid_to                (valid_to)
#
# Foreign Keys
#
#  cfr_title_id  (cfr_title_id => cfr_titles.id)
#  snapshot_id   (snapshot_id => snapshots.id)
#
class CfrTitleVersion < ApplicationRecord
  # Associations
  belongs_to :cfr_title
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
