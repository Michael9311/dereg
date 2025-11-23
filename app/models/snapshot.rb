# == Schema Information
#
# Table name: snapshots
#
#  id                                  :integer          not null, primary key
#  archived                            :boolean          default(FALSE), not null
#  character_count                     :integer          default(0), not null
#  character_count_delta_from_first    :integer          default(0)
#  character_count_delta_from_previous :integer          default(0)
#  content_hash                        :string
#  fetched_at                          :datetime
#  part                                :string
#  size_bytes                          :integer
#  snapshot_date                       :date             not null
#  source_url                          :string
#  title                               :string           not null
#  word_count                          :integer          default(0), not null
#  word_count_delta_from_first         :integer          default(0)
#  word_count_delta_from_previous      :integer          default(0)
#  xml_content                         :text
#  created_at                          :datetime         not null
#  updated_at                          :datetime         not null
#
# Indexes
#
#  index_snapshots_on_archived                        (archived)
#  index_snapshots_on_content_hash                    (content_hash)
#  index_snapshots_on_snapshot_date                   (snapshot_date)
#  index_snapshots_on_title                           (title)
#  index_snapshots_on_word_count                      (word_count)
#  index_snapshots_on_word_count_delta_from_first     (word_count_delta_from_first)
#  index_snapshots_on_word_count_delta_from_previous  (word_count_delta_from_previous)
#  index_snapshots_uniqueness                         (title,snapshot_date,part) UNIQUE
#
class Snapshot < ApplicationRecord
  # Default scope to exclude archived snapshots from all queries
  default_scope { where(archived: false) }

  validates :title, presence: true
  validates :snapshot_date, presence: true
  validates :xml_content, presence: true
  validates :snapshot_date, uniqueness: { scope: [:title, :part] }

  scope :by_title, ->(title) { where(title: title) }
  scope :by_date, ->(date) { where(snapshot_date: date) }
  scope :full_snapshots, -> { where(part: nil) }
  scope :partial_snapshots, -> { where.not(part: nil) }
  scope :archived, -> { unscoped.where(archived: true) }

  # Check if a snapshot exists for the given title/date/part combination
  def self.exists_for?(title:, date:, part: nil)
    where(title: title, snapshot_date: date, part: part).exists?
  end

  # Find the closest snapshot on or before a given date
  def self.closest_to(title:, date:, part: nil)
    where(title: title, part: part)
      .where("snapshot_date <= ?", date)
      .order(snapshot_date: :desc)
      .first
  end

  # Calculate content hash before save
  before_save :calculate_content_hash, if: -> { xml_content.present? && content_hash.blank? }
  before_save :ensure_utf8_encoding

  private

  def calculate_content_hash
    self.content_hash = Digest::MD5.hexdigest(xml_content)
  end

  def ensure_utf8_encoding
    if xml_content.present?
      # Force encoding to UTF-8, replacing invalid characters
      self.xml_content = xml_content.force_encoding('UTF-8').scrub('?')
    end
  end
end
