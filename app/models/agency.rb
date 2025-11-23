# == Schema Information
#
# Table name: agencies
#
#  id                :integer          not null, primary key
#  display_name      :string
#  latest_word_count :integer          default(0)
#  name              :string           not null
#  short_name        :string
#  slug              :string           not null
#  sortable_name     :string
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#  parent_agency_id  :integer
#
# Indexes
#
#  index_agencies_on_latest_word_count  (latest_word_count)
#  index_agencies_on_parent_agency_id   (parent_agency_id)
#  index_agencies_on_slug               (slug) UNIQUE
#
# Foreign Keys
#
#  parent_agency_id  (parent_agency_id => agencies.id)
#
class Agency < ApplicationRecord
  # Associations
  belongs_to :parent_agency, class_name: "Agency", optional: true
  has_many :child_agencies, class_name: "Agency", foreign_key: :parent_agency_id
  has_many :agency_chapter_mappings, dependent: :destroy
  has_many :cfr_chapters, through: :agency_chapter_mappings
  has_many :agency_snapshots, dependent: :destroy
  has_one :agency_snapshot_aggregate, dependent: :destroy

  # Validations
  validates :slug, presence: true, uniqueness: true
  validates :name, presence: true

  # Get all sections under this agency (through chapters)
  def cfr_sections
    CfrSection.joins(cfr_part: { cfr_chapter: :agency_chapter_mappings })
              .where(agency_chapter_mappings: { agency_id: id })
  end

  # Get snapshot for a specific date (uses preloaded snapshots if available)
  def snapshot_at(date)
    agency_snapshots.find { |snapshot| snapshot.snapshot_date == date }
  end

  # Get word count at a specific date (prefers cached snapshot)
  def word_count_at(date)
    # Try to use cached snapshot first
    snapshot = snapshot_at(date)
    return snapshot.word_count if snapshot

    # Fall back to calculating from sections
    CfrSectionVersion
      .joins(cfr_section: { cfr_part: { cfr_chapter: :agency_chapter_mappings } })
      .where(agency_chapter_mappings: { agency_id: id })
      .where("valid_from <= ?", date)
      .where("valid_to IS NULL OR valid_to > ?", date)
      .sum(:word_count)
  end

  # Include child agencies in word count (for department rollups)
  def total_word_count_at(date, include_children: false)
    count = word_count_at(date)
    if include_children
      count += child_agencies.sum { |child| child.total_word_count_at(date, include_children: true) }
    end
    count
  end
end
