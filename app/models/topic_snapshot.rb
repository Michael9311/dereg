# == Schema Information
#
# Table name: topic_snapshots
#
#  id                                  :integer          not null, primary key
#  character_count                     :integer          default(0)
#  character_count_delta_from_first    :integer
#  character_count_delta_from_previous :integer
#  snapshot_date                       :date
#  word_count                          :integer          default(0)
#  word_count_delta_from_first         :integer
#  word_count_delta_from_previous      :integer
#  created_at                          :datetime         not null
#  updated_at                          :datetime         not null
#  topic_id                            :integer          not null
#
# Indexes
#
#  index_topic_snapshots_on_snapshot_date               (snapshot_date)
#  index_topic_snapshots_on_topic_id                    (topic_id)
#  index_topic_snapshots_on_topic_id_and_snapshot_date  (topic_id,snapshot_date) UNIQUE
#  index_topic_snapshots_on_word_count                  (word_count)
#
# Foreign Keys
#
#  topic_id  (topic_id => topics.id)
#
class TopicSnapshot < ApplicationRecord
  belongs_to :topic

  validates :topic_id, uniqueness: { scope: :snapshot_date }
  validates :snapshot_date, presence: true
end
