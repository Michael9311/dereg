# == Schema Information
#
# Table name: cfr_part_versions
#
#  id          :integer          not null, primary key
#  name        :string
#  valid_from  :date             not null
#  valid_to    :date
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  cfr_part_id :integer          not null
#  snapshot_id :integer          not null
#
# Indexes
#
#  idx_on_cfr_part_id_valid_from_valid_to_27fd4c1ee5  (cfr_part_id,valid_from,valid_to)
#  index_cfr_part_versions_on_cfr_part_id             (cfr_part_id)
#  index_cfr_part_versions_on_snapshot_id             (snapshot_id)
#  index_cfr_part_versions_on_valid_from              (valid_from)
#  index_cfr_part_versions_on_valid_to                (valid_to)
#
# Foreign Keys
#
#  cfr_part_id  (cfr_part_id => cfr_parts.id)
#  snapshot_id  (snapshot_id => snapshots.id)
#
require "test_helper"

class CfrPartVersionTest < ActiveSupport::TestCase
  # test "the truth" do
  #   assert true
  # end
end
