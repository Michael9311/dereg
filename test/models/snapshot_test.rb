# == Schema Information
#
# Table name: snapshots
#
#  id              :integer          not null, primary key
#  character_count :integer          default(0), not null
#  content_hash    :string
#  fetched_at      :datetime
#  part            :string
#  size_bytes      :integer
#  snapshot_date   :date             not null
#  source_url      :string
#  title           :string           not null
#  word_count      :integer          default(0), not null
#  xml_content     :text
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#
# Indexes
#
#  index_snapshots_on_content_hash   (content_hash)
#  index_snapshots_on_snapshot_date  (snapshot_date)
#  index_snapshots_on_title          (title)
#  index_snapshots_on_word_count     (word_count)
#  index_snapshots_uniqueness        (title,snapshot_date,part) UNIQUE
#
require "test_helper"

class SnapshotTest < ActiveSupport::TestCase
  # test "the truth" do
  #   assert true
  # end
end
