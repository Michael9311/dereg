require "httparty"

class EcfrClient
  include HTTParty
  base_uri "https://ecfr.gov/api/versioner/v1"

  class Error < StandardError; end
  class RequestError < Error; end
  class ParseError < Error; end

  def initialize
    @default_options = {
      headers: {
        "User-Agent" => "USDS-Challenge-Scraper/1.0",
        "Accept" => "application/json"
      },
      timeout: 120,        # 2 minutes for large XML downloads
      open_timeout: 30     # 30 seconds to establish connection
    }
  end

  def fetch_versions(title:)
    endpoint = "/versions/title-#{title}.json"

    response = make_request_with_retry(endpoint)
    parse_response(response)
  rescue JSON::ParserError => e
    raise ParseError, "Failed to parse JSON response: #{e.message}"
  rescue StandardError => e
    raise RequestError, "Request failed: #{e.message}"
  end

  def fetch_full_xml(title:, date:, part: nil, chapter: nil)
    endpoint = "/full/#{date}/title-#{title}.xml"

    # Add query parameters
    params = []
    params << "chapter=#{chapter}" if chapter
    params << "part=#{part}" if part
    endpoint += "?#{params.join('&')}" if params.any?

    # Need to override Accept header for XML
    options = @default_options.merge(
      headers: @default_options[:headers].merge("Accept" => "application/xml")
    )

    response = make_request_with_retry(endpoint, options: options)
    response.body
  rescue RequestError => e
    # 404 is expected for content that didn't exist on that date
    if e.message.include?("404")
      Rails.logger.info "Content not found: #{endpoint} (may not have existed on #{date})"
      return nil
    end

    raise
  end

  def fetch_structure(title:, date:)
    endpoint = "/structure/#{date}/title-#{title}.json"

    response = make_request_with_retry(endpoint)
    parse_response(response)
  rescue JSON::ParserError => e
    raise ParseError, "Failed to parse JSON response: #{e.message}"
  rescue StandardError => e
    raise RequestError, "Request failed: #{e.message}"
  end

  private

  def make_request_with_retry(endpoint, retries: 3, options: nil)
    request_options = options || @default_options

    begin
      response = self.class.get(endpoint, request_options)
      handle_response(response)
    rescue HTTParty::Error, Timeout::Error, Errno::ECONNREFUSED, Errno::EHOSTUNREACH, Net::ReadTimeout, Net::OpenTimeout => e
      raise RequestError, "Network error: #{e.message}"
    end
  end

  def handle_response(response)
    case response.code
    when 200..299
      response
    when 429, 503
      raise RequestError, "Rate limited or service unavailable: #{response.code} #{response.message}"
    else
      raise RequestError, "HTTP #{response.code}: #{response.message}"
    end
  end

  def parse_response(response)
    # The API returns application/octet-stream for JSON, so we need to manually parse
    JSON.parse(response.body)
  end
end
