# == Schema Information
#
# Table name: cfr_title_versions
#
#  id           :integer          not null, primary key
#  name         :string
#  valid_from   :date             not null
#  valid_to     :date
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  cfr_title_id :integer          not null
#  snapshot_id  :integer          not null
#
# Indexes
#
#  idx_on_cfr_title_id_valid_from_valid_to_74c9725ee0  (cfr_title_id,valid_from,valid_to)
#  index_cfr_title_versions_on_cfr_title_id            (cfr_title_id)
#  index_cfr_title_versions_on_snapshot_id             (snapshot_id)
#  index_cfr_title_versions_on_valid_from              (valid_from)
#  index_cfr_title_versions_on_valid_to                (valid_to)
#
# Foreign Keys
#
#  cfr_title_id  (cfr_title_id => cfr_titles.id)
#  snapshot_id   (snapshot_id => snapshots.id)
#
require "test_helper"

class CfrTitleVersionTest < ActiveSupport::TestCase
  # test "the truth" do
  #   assert true
  # end
end
