require "test_helper"
require "webmock/minitest"

class EcfrClientTest < ActiveSupport::TestCase
  setup do
    @client = EcfrClient.new
    WebMock.disable_net_connect!(allow_localhost: true)
  end

  teardown do
    WebMock.reset!
  end

  test "should fetch versions successfully" do
    stub_request(:get, "https://ecfr.gov/api/versioner/v1/versions/title-1.json")
      .to_return(
        status: 200,
        body: { content_versions: [ { identifier: "§ 1.1", title: "1", part: "1", date: "2024-01-01" } ] }.to_json,
        headers: { "Content-Type" => "application/json" }
      )

    result = @client.fetch_versions(title: "1")
    assert_equal 1, result["content_versions"].length
    assert_equal "§ 1.1", result["content_versions"].first["identifier"]
  end

  test "should retry on rate limit" do
    stub_request(:get, "https://ecfr.gov/api/versioner/v1/versions/title-1.json")
      .to_return(status: 429)
      .times(2)
      .then
      .to_return(
        status: 200,
        body: { content_versions: [] }.to_json,
        headers: { "Content-Type" => "application/json" }
      )

    result = @client.fetch_versions(title: "1")
    assert_equal [], result["content_versions"]
  end

  test "should raise error after max retries" do
    stub_request(:get, "https://ecfr.gov/api/versioner/v1/versions/title-1.json")
      .to_return(status: 429)
      .times(3)

    assert_raises(EcfrClient::RequestError) do
      @client.fetch_versions(title: "1")
    end
  end

  test "should handle 404 errors" do
    stub_request(:get, "https://ecfr.gov/api/versioner/v1/versions/title-999.json")
      .to_return(status: 404)

    assert_raises(EcfrClient::RequestError) do
      @client.fetch_versions(title: "999")
    end
  end
end
