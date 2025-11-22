class FetchVersionsJob < ApplicationJob
  queue_as :default

  def perform(title)
    puts "=" * 60
    puts "FetchVersionsJob - Title #{title}"
    puts "=" * 60
    Rails.logger.info "Starting FetchVersionsJob for Title #{title}"

    scraper = VersionScraper.new(title: title.to_s)
    result = scraper.scrape

    puts "✓ Fetched #{result[:persisted_count]} version records for Title #{title}"
    Rails.logger.info "✓ FetchVersionsJob completed for Title #{title}: #{result[:persisted_count]} records"

    # Automatically enqueue the next step: download snapshots
    DownloadSnapshotsJob.perform_later(title)
    puts "→ Enqueued DownloadSnapshotsJob for Title #{title}"
    puts
  rescue => e
    puts "✗ FetchVersionsJob FAILED for Title #{title}: #{e.message}"
    Rails.logger.error "✗ FetchVersionsJob failed for Title #{title}: #{e.message}"
    raise
  end
end
