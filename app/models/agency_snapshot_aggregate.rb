# == Schema Information
#
# Table name: agency_snapshot_aggregates
#
#  id                :integer          not null, primary key
#  sampled_snapshots :json
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#  agency_id         :integer          not null
#
# Indexes
#
#  index_agency_snapshot_aggregates_on_agency_id  (agency_id) UNIQUE
#
# Foreign Keys
#
#  agency_id  (agency_id => agencies.id)
#
class AgencySnapshotAggregate < ApplicationRecord
  belongs_to :agency
end
