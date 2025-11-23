# == Schema Information
#
# Table name: title_download_errors
#
#  id            :integer          not null, primary key
#  attempted_at  :datetime
#  error_message :text
#  error_type    :string
#  snapshot_date :date
#  title         :string
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#
# Indexes
#
#  index_title_download_errors_on_attempted_at             (attempted_at)
#  index_title_download_errors_on_error_type               (error_type)
#  index_title_download_errors_on_title_and_snapshot_date  (title,snapshot_date)
#
require "test_helper"

class TitleDownloadErrorTest < ActiveSupport::TestCase
  # test "the truth" do
  #   assert true
  # end
end
