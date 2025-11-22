# == Schema Information
#
# Table name: chapter_snapshots
#
#  id            :integer          not null, primary key
#  chapter       :string
#  fetched_at    :datetime
#  size_bytes    :integer
#  snapshot_date :date
#  source_url    :string
#  title         :string
#  xml_content   :text
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#
# Indexes
#
#  index_chapter_snapshots_on_snapshot_date       (snapshot_date)
#  index_chapter_snapshots_on_title               (title)
#  index_chapter_snapshots_on_title_date_chapter  (title,snapshot_date,chapter) UNIQUE
#
class ChapterSnapshot < ApplicationRecord
  validates :title, presence: true
  validates :snapshot_date, presence: true
  validates :chapter, presence: true
  validates :xml_content, presence: true
  validates :size_bytes, presence: true, numericality: { greater_than: 0 }

  # Check if a chapter snapshot already exists for a given title, date, and chapter
  def self.exists_for?(title:, date:, chapter:)
    exists?(title: title, snapshot_date: date, chapter: chapter)
  end
end
