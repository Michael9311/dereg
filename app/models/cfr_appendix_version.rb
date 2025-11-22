# == Schema Information
#
# Table name: cfr_appendix_versions
#
#  id              :integer          not null, primary key
#  content         :text
#  name            :string
#  removed         :boolean          default(FALSE)
#  valid_from      :date             not null
#  valid_to        :date
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  cfr_appendix_id :integer          not null
#  snapshot_id     :integer          not null
#
# Indexes
#
#  idx_on_cfr_appendix_id_valid_from_valid_to_ade4309d12  (cfr_appendix_id,valid_from,valid_to)
#  index_cfr_appendix_versions_on_cfr_appendix_id         (cfr_appendix_id)
#  index_cfr_appendix_versions_on_removed                 (removed)
#  index_cfr_appendix_versions_on_snapshot_id             (snapshot_id)
#  index_cfr_appendix_versions_on_valid_from              (valid_from)
#  index_cfr_appendix_versions_on_valid_to                (valid_to)
#
# Foreign Keys
#
#  cfr_appendix_id  (cfr_appendix_id => cfr_appendixes.id)
#  snapshot_id      (snapshot_id => snapshots.id)
#
class CfrAppendixVersion < ApplicationRecord
  # Associations
  belongs_to :cfr_appendix
  belongs_to :snapshot

  # Validations
  validates :valid_from, presence: true

  # Scopes
  scope :valid_on, ->(date) {
    where("valid_from <= ?", date)
      .where("valid_to IS NULL OR valid_to > ?", date)
  }

  scope :current, -> { where(valid_to: nil) }
  scope :removed, -> { where(removed: true) }
  scope :active, -> { where(removed: false) }

  # Check if this version is current
  def current?
    valid_to.nil?
  end

  # Check if this version was active on a specific date
  def active_on?(date)
    valid_from <= date && (valid_to.nil? || valid_to > date)
  end
end
