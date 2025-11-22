# == Schema Information
#
# Table name: cfr_appendixes
#
#  id          :integer          not null, primary key
#  letter      :string           not null
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  cfr_part_id :integer          not null
#
# Indexes
#
#  index_cfr_appendixes_on_cfr_part_id             (cfr_part_id)
#  index_cfr_appendixes_on_cfr_part_id_and_letter  (cfr_part_id,letter) UNIQUE
#
# Foreign Keys
#
#  cfr_part_id  (cfr_part_id => cfr_parts.id)
#
require "test_helper"

class CfrAppendixTest < ActiveSupport::TestCase
  # test "the truth" do
  #   assert true
  # end
end
