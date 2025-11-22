# == Schema Information
#
# Table name: cfr_titles
#
#  id         :integer          not null, primary key
#  name       :string
#  number     :string           not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
# Indexes
#
#  index_cfr_titles_on_number  (number) UNIQUE
#
require "test_helper"

class CfrTitleTest < ActiveSupport::TestCase
  # test "the truth" do
  #   assert true
  # end
end
