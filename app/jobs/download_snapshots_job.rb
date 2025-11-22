class DownloadSnapshotsJob < ApplicationJob
  queue_as :default
  retry_on StandardError, wait: 30.seconds, attempts: 3

  def perform(title)
    puts "=" * 60
    puts "DownloadSnapshotsJob - Title #{title}"
    puts "=" * 60
    Rails.logger.info "Starting DownloadSnapshotsJob for Title #{title}"

    downloader = SnapshotDownloader.new
    result = downloader.download_title(title.to_s)

    puts "✓ Downloaded #{result[:successful]} snapshots for Title #{title} (#{result[:skipped]} skipped, #{result[:failed]} failed)"
    Rails.logger.info "✓ DownloadSnapshotsJob completed for Title #{title}: #{result[:successful]} downloaded, #{result[:skipped]} skipped"

    # Automatically enqueue the next step: parse snapshots
    ParseSnapshotsJob.perform_later(title)
    puts "→ Enqueued ParseSnapshotsJob for Title #{title}"
    puts
  rescue => e
    puts "✗ DownloadSnapshotsJob FAILED for Title #{title}: #{e.message}"
    Rails.logger.error "✗ DownloadSnapshotsJob failed for Title #{title}: #{e.message}"
    raise
  end
end
