require "test_helper"

class VersionScraperTest < ActiveSupport::TestCase
  test "should scrape and persist versions" do
    mock_client = Minitest::Mock.new
    mock_client.expect :fetch_versions, {
      "content_versions" => [
        {
          "identifier" => "§ 1.1",
          "title" => "1",
          "part" => "1",
          "date" => "2024-01-01",
          "amendment_date" => "2024-01-01",
          "issue_date" => "2024-01-01",
          "name" => "Test Section",
          "type" => "section",
          "substantive" => true,
          "removed" => false
        }
      ]
    }, [ { title: "1" } ]

    scraper = VersionScraper.new(title: "1", client: mock_client)
    result = scraper.scrape

    assert_equal "1", result[:title]
    assert_equal 1, result[:total_versions]
    assert_equal 1, result[:persisted_count]

    mock_client.verify
  end

  test "should handle empty response" do
    mock_client = Minitest::Mock.new
    mock_client.expect :fetch_versions, { "content_versions" => [] }, [ { title: "1" } ]

    scraper = VersionScraper.new(title: "1", client: mock_client)
    result = scraper.scrape

    assert_equal 0, result[:total_versions]
    assert_equal 0, result[:persisted_count]

    mock_client.verify
  end

  test "should handle invalid response structure" do
    mock_client = Minitest::Mock.new
    mock_client.expect :fetch_versions, { "invalid" => "data" }, [ { title: "1" } ]

    scraper = VersionScraper.new(title: "1", client: mock_client)

    assert_raises(EcfrClient::ParseError) do
      scraper.scrape
    end

    mock_client.verify
  end

  test "should transform version data correctly" do
    mock_client = Minitest::Mock.new
    mock_client.expect :fetch_versions, {
      "content_versions" => [
        {
          "identifier" => "§ 2.1",
          "title" => "2",
          "part" => "2",
          "date" => "2024-06-15",
          "amendment_date" => nil,
          "issue_date" => "",
          "name" => "Another Section",
          "subpart" => "A",
          "type" => "section",
          "substantive" => false,
          "removed" => true
        }
      ]
    }, [ { title: "2" } ]

    scraper = VersionScraper.new(title: "2", client: mock_client)
    scraper.scrape

    version = ContentVersion.find_by(identifier: "§ 2.1", title: "2")
    assert_not_nil version
    assert_equal "§ 2.1", version.identifier
    assert_equal "2", version.title
    assert_equal "2", version.part
    assert_equal Date.parse("2024-06-15"), version.date
    assert_nil version.amendment_date
    assert_nil version.issue_date
    assert_equal "Another Section", version.name
    assert_equal "A", version.subpart
    assert_equal "section", version.version_type
    assert_equal false, version.substantive
    assert_equal true, version.removed

    mock_client.verify
  end
end
