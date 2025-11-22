# == Schema Information
#
# Table name: cfr_section_versions
#
#  id              :integer          not null, primary key
#  character_count :integer          default(0), not null
#  content         :text
#  removed         :boolean          default(FALSE)
#  subject         :string
#  valid_from      :date             not null
#  valid_to        :date
#  word_count      :integer          default(0), not null
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  cfr_section_id  :integer          not null
#  snapshot_id     :integer          not null
#
# Indexes
#
#  idx_on_cfr_section_id_valid_from_valid_to_5427a1f55b  (cfr_section_id,valid_from,valid_to)
#  index_cfr_section_versions_on_cfr_section_id          (cfr_section_id)
#  index_cfr_section_versions_on_removed                 (removed)
#  index_cfr_section_versions_on_snapshot_id             (snapshot_id)
#  index_cfr_section_versions_on_valid_from              (valid_from)
#  index_cfr_section_versions_on_valid_to                (valid_to)
#  index_cfr_section_versions_on_word_count              (word_count)
#
# Foreign Keys
#
#  cfr_section_id  (cfr_section_id => cfr_sections.id)
#  snapshot_id     (snapshot_id => snapshots.id)
#
require "test_helper"

class CfrSectionVersionTest < ActiveSupport::TestCase
  # test "the truth" do
  #   assert true
  # end
end
