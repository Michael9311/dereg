# == Schema Information
#
# Table name: agency_snapshots
#
#  id                                  :integer          not null, primary key
#  character_count                     :integer          default(0), not null
#  character_count_delta_from_first    :integer          default(0)
#  character_count_delta_from_previous :integer          default(0)
#  content_hash                        :string
#  snapshot_date                       :date             not null
#  word_count                          :integer          default(0), not null
#  word_count_delta_from_first         :integer          default(0)
#  word_count_delta_from_previous      :integer          default(0)
#  created_at                          :datetime         not null
#  updated_at                          :datetime         not null
#  agency_id                           :integer          not null
#
# Indexes
#
#  index_agency_snapshots_on_agency_id                    (agency_id)
#  index_agency_snapshots_on_agency_id_and_snapshot_date  (agency_id,snapshot_date) UNIQUE
#  index_agency_snapshots_on_content_hash                 (content_hash)
#  index_agency_snapshots_on_snapshot_date                (snapshot_date)
#  index_agency_snapshots_on_word_count                   (word_count)
#
# Foreign Keys
#
#  agency_id  (agency_id => agencies.id)
#
require "test_helper"

class AgencySnapshotTest < ActiveSupport::TestCase
  # test "the truth" do
  #   assert true
  # end
end
