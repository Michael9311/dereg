require "test_helper"

class CfrTitlesControllerTest < ActionDispatch::IntegrationTest
  test "should get index" do
    get cfr_titles_index_url
    assert_response :success
  end

  test "should get show" do
    get cfr_titles_show_url
    assert_response :success
  end
end
