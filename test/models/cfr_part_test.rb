# == Schema Information
#
# Table name: cfr_parts
#
#  id             :integer          not null, primary key
#  number         :string           not null
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#  cfr_chapter_id :integer          not null
#
# Indexes
#
#  index_cfr_parts_on_cfr_chapter_id             (cfr_chapter_id)
#  index_cfr_parts_on_cfr_chapter_id_and_number  (cfr_chapter_id,number) UNIQUE
#
# Foreign Keys
#
#  cfr_chapter_id  (cfr_chapter_id => cfr_chapters.id)
#
require "test_helper"

class CfrPartTest < ActiveSupport::TestCase
  # test "the truth" do
  #   assert true
  # end
end
