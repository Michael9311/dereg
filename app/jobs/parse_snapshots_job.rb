class ParseSnapshotsJob < ApplicationJob
  queue_as :default

  def perform(title)
    puts "=" * 60
    puts "ParseSnapshotsJob - Title #{title}"
    puts "=" * 60
    Rails.logger.info "Starting ParseSnapshotsJob for Title #{title}"

    snapshots = Snapshot.where(title: title.to_s).order(:snapshot_date)

    if snapshots.empty?
      puts "⚠ No snapshots found for Title #{title}"
      Rails.logger.warn "No snapshots found for Title #{title}"
      return
    end

    puts "Found #{snapshots.count} snapshots to parse"

    successful = 0
    failed = 0

    snapshots.each_with_index do |snapshot, index|
      begin
        parser = SnapshotParser.new(snapshot)
        parser.parse
        successful += 1
        puts "  ✓ [#{index + 1}/#{snapshots.count}] Parsed #{snapshot.snapshot_date}"
        Rails.logger.info "  ✓ Parsed snapshot #{snapshot.snapshot_date} for Title #{title}"
      rescue => e
        failed += 1
        puts "  ✗ [#{index + 1}/#{snapshots.count}] Failed #{snapshot.snapshot_date}: #{e.message}"
        Rails.logger.error "  ✗ Failed to parse snapshot #{snapshot.snapshot_date} for Title #{title}: #{e.message}"
      end
    end

    puts "✓ ParseSnapshotsJob completed for Title #{title}: #{successful} parsed, #{failed} failed"
    puts "✓ TITLE #{title} COMPLETE!"
    puts
    Rails.logger.info "✓ ParseSnapshotsJob completed for Title #{title}: #{successful} parsed, #{failed} failed"
  rescue => e
    puts "✗ ParseSnapshotsJob FAILED for Title #{title}: #{e.message}"
    Rails.logger.error "✗ ParseSnapshotsJob failed for Title #{title}: #{e.message}"
    raise
  end
end
