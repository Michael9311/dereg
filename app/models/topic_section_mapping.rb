# == Schema Information
#
# Table name: topic_section_mappings
#
#  id             :integer          not null, primary key
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#  cfr_section_id :integer          not null
#  topic_id       :integer          not null
#
# Indexes
#
#  index_topic_section_mappings_on_cfr_section_id     (cfr_section_id)
#  index_topic_section_mappings_on_topic_and_section  (topic_id,cfr_section_id) UNIQUE
#  index_topic_section_mappings_on_topic_id           (topic_id)
#
# Foreign Keys
#
#  cfr_section_id  (cfr_section_id => cfr_sections.id)
#  topic_id        (topic_id => topics.id)
#
class TopicSectionMapping < ApplicationRecord
  belongs_to :topic
  belongs_to :cfr_section

  validates :topic_id, uniqueness: { scope: :cfr_section_id }
end
