# == Schema Information
#
# Table name: agencies
#
#  id                :integer          not null, primary key
#  display_name      :string
#  latest_word_count :integer          default(0)
#  name              :string           not null
#  short_name        :string
#  slug              :string           not null
#  sortable_name     :string
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#  parent_agency_id  :integer
#
# Indexes
#
#  index_agencies_on_latest_word_count  (latest_word_count)
#  index_agencies_on_parent_agency_id   (parent_agency_id)
#  index_agencies_on_slug               (slug) UNIQUE
#
# Foreign Keys
#
#  parent_agency_id  (parent_agency_id => agencies.id)
#
require "test_helper"

class AgencyTest < ActiveSupport::TestCase
  # test "the truth" do
  #   assert true
  # end
end
