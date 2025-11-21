# == Schema Information
#
# Table name: titles
#
#  id                :integer          not null, primary key
#  latest_amended_on :date
#  latest_issue_date :date
#  name              :string
#  number            :integer          not null
#  reserved          :boolean          default(FALSE)
#  up_to_date_as_of  :date
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#
# Indexes
#
#  index_titles_on_number  (number) UNIQUE
#
require "test_helper"

class TitleTest < ActiveSupport::TestCase
  # test "the truth" do
  #   assert true
  # end
end
