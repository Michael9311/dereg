# == Schema Information
#
# Table name: topic_snapshot_aggregates
#
#  id                :integer          not null, primary key
#  sampled_snapshots :json
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#  topic_id          :integer          not null
#
# Indexes
#
#  index_topic_snapshot_aggregates_on_topic_id  (topic_id) UNIQUE
#
# Foreign Keys
#
#  topic_id  (topic_id => topics.id)
#
require "test_helper"

class TopicSnapshotAggregateTest < ActiveSupport::TestCase
  # test "the truth" do
  #   assert true
  # end
end
