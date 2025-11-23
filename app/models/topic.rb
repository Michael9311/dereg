# == Schema Information
#
# Table name: topics
#
#  id              :integer          not null, primary key
#  description     :text
#  keyword_pattern :text
#  name            :string
#  slug            :string
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#
# Indexes
#
#  index_topics_on_slug  (slug) UNIQUE
#
class Topic < ApplicationRecord
  has_many :topic_section_mappings, dependent: :destroy
  has_many :cfr_sections, through: :topic_section_mappings
  has_many :topic_snapshots, dependent: :destroy
  has_one :topic_snapshot_aggregate, dependent: :destroy

  validates :name, presence: true
  validates :slug, presence: true, uniqueness: true

  # Get total word count at a specific date
  def word_count_at(date)
    topic_snapshots.where("snapshot_date <= ?", date).order(snapshot_date: :desc).first&.word_count || 0
  end

  # Get total word count including all sections at a given date
  def total_word_count_at(date)
    cfr_sections.joins(:section_versions)
      .where("cfr_section_versions.valid_from <= ?", date)
      .where("cfr_section_versions.valid_to IS NULL OR cfr_section_versions.valid_to > ?", date)
      .sum(:word_count)
  end
end
