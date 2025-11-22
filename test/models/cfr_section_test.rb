# == Schema Information
#
# Table name: cfr_sections
#
#  id          :integer          not null, primary key
#  identifier  :string           not null
#  number      :string           not null
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  cfr_part_id :integer          not null
#
# Indexes
#
#  index_cfr_sections_on_cfr_part_id             (cfr_part_id)
#  index_cfr_sections_on_cfr_part_id_and_number  (cfr_part_id,number) UNIQUE
#  index_cfr_sections_on_identifier              (identifier)
#
# Foreign Keys
#
#  cfr_part_id  (cfr_part_id => cfr_parts.id)
#
require "test_helper"

class CfrSectionTest < ActiveSupport::TestCase
  # test "the truth" do
  #   assert true
  # end
end
