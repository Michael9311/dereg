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
      timeout: 30,
      open_timeout: 10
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
    attempts = 0
    request_options = options || @default_options

    begin
      attempts += 1
      response = self.class.get(endpoint, request_options)

      handle_response(response, attempts, retries)
    rescue HTTParty::Error, Timeout::Error, Errno::ECONNREFUSED, Errno::EHOSTUNREACH => e
      if attempts < retries
        Rails.logger.warn "Network error: #{e.message}. Retrying (#{attempts}/#{retries})..."
        sleep(2 ** attempts)
        retry
      else
        raise RequestError, "Network error after #{retries} retries: #{e.message}"
      end
    end
  end

  def handle_response(response, attempts, retries)
    case response.code
    when 200..299
      response
    when 429, 503
      if attempts < retries
        sleep_time = 2 ** attempts
        Rails.logger.warn "Rate limited or service unavailable (#{response.code}). Retrying in #{sleep_time}s..."
        sleep(sleep_time)
        raise Errno::EAGAIN
      else
        raise RequestError, "Request failed after #{retries} retries: #{response.code} #{response.message}"
      end
    else
      raise RequestError, "HTTP #{response.code}: #{response.message}"
    end
  end

  def parse_response(response)
    # The API returns application/octet-stream for JSON, so we need to manually parse
    JSON.parse(response.body)
  end
end
