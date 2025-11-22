class DownloadSampledSnapshotsJob < ApplicationJob
  queue_as :default
  retry_on StandardError, wait: 30.seconds, attempts: 3

  def perform(title, strategy: :yearly)
    puts "=" * 60
    puts "DownloadSampledSnapshotsJob - Title #{title} (#{strategy} sampling)"
    puts "=" * 60
    Rails.logger.info "Starting DownloadSampledSnapshotsJob (#{strategy.to_s.upcase}) for Title #{title}"

    downloader = SnapshotDownloader.new
    result = downloader.download_title(title.to_s, sample: true, sample_strategy: strategy)

    puts "✓ Downloaded #{result[:successful]} sampled snapshots for Title #{title} (#{result[:skipped]} skipped, #{result[:failed]} failed)"
    Rails.logger.info "✓ DownloadSampledSnapshotsJob completed for Title #{title}: #{result[:successful]} downloaded, #{result[:skipped]} skipped"

    # Automatically enqueue the next step: parse snapshots
    ParseSnapshotsJob.perform_later(title)
    puts "→ Enqueued ParseSnapshotsJob for Title #{title}"
    puts
  rescue => e
    puts "✗ DownloadSampledSnapshotsJob FAILED for Title #{title}: #{e.message}"
    Rails.logger.error "✗ DownloadSampledSnapshotsJob failed for Title #{title}: #{e.message}"
    raise
  end
end
