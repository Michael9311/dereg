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
require "test_helper"

class SnapshotTest < ActiveSupport::TestCase
  # test "the truth" do
  #   assert true
  # end
end
