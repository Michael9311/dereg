# == Schema Information
#
# Table name: cfr_chapters
#
#  id           :integer          not null, primary key
#  number       :string           not null
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  cfr_title_id :integer          not null
#
# Indexes
#
#  index_cfr_chapters_on_cfr_title_id             (cfr_title_id)
#  index_cfr_chapters_on_cfr_title_id_and_number  (cfr_title_id,number) UNIQUE
#
# Foreign Keys
#
#  cfr_title_id  (cfr_title_id => cfr_titles.id)
#
require "test_helper"

class CfrChapterTest < ActiveSupport::TestCase
  # test "the truth" do
  #   assert true
  # end
end
