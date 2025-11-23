# == Schema Information
#
# Table name: agencies
#
#  id                       :integer          not null, primary key
#  display_name             :string
#  latest_word_count        :integer          default(0)
#  name                     :string           not null
#  short_name               :string
#  slug                     :string           not null
#  sortable_name            :string
#  word_count_growth_1_year :decimal(5, 2)
#  word_count_growth_5_year :decimal(5, 2)
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  parent_agency_id         :integer
#
# Indexes
#
#  index_agencies_on_latest_word_count         (latest_word_count)
#  index_agencies_on_parent_agency_id          (parent_agency_id)
#  index_agencies_on_slug                      (slug) UNIQUE
#  index_agencies_on_word_count_growth_1_year  (word_count_growth_1_year)
#  index_agencies_on_word_count_growth_5_year  (word_count_growth_5_year)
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

  # Find the closest snapshot to a target date within a tolerance window
  def snapshot_closest_to(target_date, tolerance: 30.days)
    # If snapshots are preloaded, search in memory
    if agency_snapshots.loaded?
      agency_snapshots
        .select { |s| (s.snapshot_date - target_date).abs <= tolerance }
        .min_by { |s| (s.snapshot_date - target_date).abs }
    else
      # Otherwise query the database
      agency_snapshots
        .where("snapshot_date BETWEEN ? AND ?", target_date - tolerance, target_date + tolerance)
        .order(Arel.sql("ABS(julianday(snapshot_date) - julianday('#{target_date}'))"))
        .first
    end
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

  # Get content hash at a specific date (prefers cached snapshot)
  def content_hash_at(date)
    require 'digest'

    # Try to use cached snapshot first
    snapshot = snapshot_at(date)
    return snapshot.content_hash if snapshot&.content_hash

    # Fall back to computing from section content
    # Get all section versions for this agency at this date
    section_versions = CfrSectionVersion
      .joins(cfr_section: { cfr_part: { cfr_chapter: :agency_chapter_mappings } })
      .where(agency_chapter_mappings: { agency_id: id })
      .where("valid_from <= ?", date)
      .where("valid_to IS NULL OR valid_to > ?", date)
      .includes(:cfr_section)
      .order("cfr_sections.identifier")

    # Return empty hash if no sections
    return Digest::MD5.hexdigest("") if section_versions.empty?

    # Concatenate all section content (ordered by identifier for consistency)
    concatenated_content = section_versions.map { |v| v.content.to_s }.join("\n")

    # Compute MD5 hash
    Digest::MD5.hexdigest(concatenated_content)
  end
end
