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
class TitleDownloadError < ApplicationRecord
  validates :title, presence: true
  validates :snapshot_date, presence: true
  validates :error_type, presence: true
  validates :error_message, presence: true
  validates :attempted_at, presence: true

  # Error types
  TIMEOUT = "timeout"
  HTTP_ERROR = "http_error"
  NETWORK_ERROR = "network_error"
  PARSE_ERROR = "parse_error"
  UNKNOWN = "unknown"

  # Log a download error
  def self.log_error(title:, date:, error:)
    error_type = categorize_error(error)

    create!(
      title: title,
      snapshot_date: date,
      error_type: error_type,
      error_message: error.message,
      attempted_at: Time.current
    )
  end

  private

  def self.categorize_error(error)
    case error
    when Timeout::Error, Net::ReadTimeout, Net::OpenTimeout
      TIMEOUT
    when EcfrClient::RequestError
      if error.message.include?("timeout") || error.message.include?("Timeout") || error.message.include?("504")
        TIMEOUT
      elsif error.message.include?("429") || error.message.include?("503")
        HTTP_ERROR
      elsif error.message.include?("Network error") || error.message.include?("ECONNREFUSED") || error.message.include?("EHOSTUNREACH")
        NETWORK_ERROR
      else
        HTTP_ERROR
      end
    when EcfrClient::ParseError
      PARSE_ERROR
    when Errno::ECONNREFUSED, Errno::EHOSTUNREACH, SocketError
      NETWORK_ERROR
    else
      UNKNOWN
    end
  end
end
