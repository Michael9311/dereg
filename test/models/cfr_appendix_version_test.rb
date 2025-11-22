# == Schema Information
#
# Table name: cfr_appendix_versions
#
#  id              :integer          not null, primary key
#  content         :text
#  name            :string
#  removed         :boolean          default(FALSE)
#  valid_from      :date             not null
#  valid_to        :date
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  cfr_appendix_id :integer          not null
#  snapshot_id     :integer          not null
#
# Indexes
#
#  idx_on_cfr_appendix_id_valid_from_valid_to_ade4309d12  (cfr_appendix_id,valid_from,valid_to)
#  index_cfr_appendix_versions_on_cfr_appendix_id         (cfr_appendix_id)
#  index_cfr_appendix_versions_on_removed                 (removed)
#  index_cfr_appendix_versions_on_snapshot_id             (snapshot_id)
#  index_cfr_appendix_versions_on_valid_from              (valid_from)
#  index_cfr_appendix_versions_on_valid_to                (valid_to)
#
# Foreign Keys
#
#  cfr_appendix_id  (cfr_appendix_id => cfr_appendixes.id)
#  snapshot_id      (snapshot_id => snapshots.id)
#
require "test_helper"

class CfrAppendixVersionTest < ActiveSupport::TestCase
  # test "the truth" do
  #   assert true
  # end
end
