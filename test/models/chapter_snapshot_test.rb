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
require "test_helper"

class ChapterSnapshotTest < ActiveSupport::TestCase
  # test "the truth" do
  #   assert true
  # end
end
