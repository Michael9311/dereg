namespace :snapshots do
  desc "Archive high-frequency snapshots down to quarterly sampling"
  task archive_hifi_snapshots: :environment do
    dry_run = ENV['DRY_RUN'] == 'true'
    threshold = ENV['THRESHOLD']&.to_i || 50  # Archive if more than 50 snapshots

    puts "=" * 70
    puts "ARCHIVING HIGH-FREQUENCY SNAPSHOTS TO QUARTERLY SAMPLING"
    puts "=" * 70
    puts "Mode: #{dry_run ? 'DRY RUN (no changes will be made)' : 'LIVE'}"
    puts "Threshold: Will archive titles with more than #{threshold} snapshots"
    puts ""

    # Get all titles and their snapshot counts (using unscoped to see all snapshots)
    titles_with_counts = Snapshot.unscoped
      .group(:title)
      .having("COUNT(*) > ?", threshold)
      .order(Arel.sql("COUNT(*) DESC"))
      .count

    if titles_with_counts.empty?
      puts "No titles found with more than #{threshold} snapshots."
      puts "All titles are already at reasonable sampling rates."
      return
    end

    puts "Found #{titles_with_counts.count} titles with excessive snapshots:"
    puts ""

    total_kept = 0
    total_archived = 0

    titles_with_counts.each do |title, count|
      puts "Processing: Title #{title} (#{count} snapshots)"

      # Get all snapshots for this title (unscoped to see archived ones too)
      all_snapshots = Snapshot.unscoped
        .where(title: title)
        .order(:snapshot_date)
        .to_a

      # Determine which snapshots to keep
      snapshots_to_keep = []

      # Always keep first and last
      snapshots_to_keep << all_snapshots.first
      snapshots_to_keep << all_snapshots.last

      # Group remaining snapshots by year-quarter
      middle_snapshots = all_snapshots[1...-1] || []
      quarterly_groups = middle_snapshots.group_by do |snapshot|
        year = snapshot.snapshot_date.year
        quarter = (snapshot.snapshot_date.month - 1) / 3 + 1
        "#{year}-Q#{quarter}"
      end

      # For each quarter, keep the snapshot closest to mid-quarter
      quarterly_groups.each do |quarter_key, snapshots|
        # Calculate mid-quarter date
        year, quarter_str = quarter_key.split('-')
        quarter = quarter_str[1].to_i
        mid_month = (quarter - 1) * 3 + 2  # February, May, August, November
        mid_date = Date.new(year.to_i, mid_month, 15)

        # Find snapshot closest to mid-quarter
        closest = snapshots.min_by { |s| (s.snapshot_date - mid_date).abs }
        snapshots_to_keep << closest
      end

      snapshots_to_keep.uniq!
      snapshots_to_archive = all_snapshots - snapshots_to_keep

      kept_count = snapshots_to_keep.count
      archived_count = snapshots_to_archive.count

      total_kept += kept_count
      total_archived += archived_count

      puts "  → Keeping #{kept_count} snapshots (first, last, + quarterly)"
      puts "  → Archiving #{archived_count} snapshots"

      if !dry_run && archived_count > 0
        # Mark snapshots as archived
        snapshot_ids = snapshots_to_archive.map(&:id)
        Snapshot.unscoped.where(id: snapshot_ids).update_all(archived: true)
        puts "  ✓ Archived #{archived_count} snapshots"
      elsif dry_run && archived_count > 0
        puts "  [DRY RUN] Would archive #{archived_count} snapshots"
      end

      puts ""
    end

    puts "=" * 70
    puts "ARCHIVING SUMMARY"
    puts "=" * 70
    puts "Titles processed: #{titles_with_counts.count}"
    puts "Snapshots kept: #{total_kept}"
    puts "Snapshots archived: #{total_archived}"

    if dry_run
      puts ""
      puts "This was a DRY RUN. No changes were made."
      puts "Run without DRY_RUN=true to actually archive snapshots:"
      puts "  bin/rails snapshots:archive_hifi_snapshots"
    else
      puts ""
      puts "Archiving complete!"
      puts "Archived snapshots are excluded from all queries by default."
      puts "To see archived snapshots: Snapshot.archived"
      puts "To see all snapshots: Snapshot.unscoped"
    end
  end

  desc "Unarchive snapshots for a specific title"
  task unarchive_title: :environment do
    title = ENV['TITLE']

    unless title
      puts "ERROR: Please specify a title number"
      puts "Usage: bin/rails snapshots:unarchive_title TITLE=40"
      exit 1
    end

    archived_count = Snapshot.unscoped.where(title: title, archived: true).count

    if archived_count == 0
      puts "No archived snapshots found for Title #{title}"
      return
    end

    puts "Found #{archived_count} archived snapshots for Title #{title}"
    print "Unarchive all of them? (y/n): "

    confirmation = STDIN.gets.chomp.downcase

    if confirmation == 'y'
      Snapshot.unscoped.where(title: title, archived: true).update_all(archived: false)
      puts "✓ Unarchived #{archived_count} snapshots for Title #{title}"
    else
      puts "Cancelled. No changes made."
    end
  end

  desc "Show snapshot statistics by title"
  task stats: :environment do
    puts "=" * 70
    puts "SNAPSHOT STATISTICS BY TITLE"
    puts "=" * 70
    puts ""

    # Get counts for all titles (active snapshots only)
    active_counts = Snapshot.group(:title).order(:title).count
    archived_counts = Snapshot.unscoped.where(archived: true).group(:title).count

    puts "Title | Active Snapshots | Archived | Total"
    puts "-" * 70

    all_titles = (active_counts.keys + archived_counts.keys).uniq.sort

    all_titles.each do |title|
      active = active_counts[title] || 0
      archived = archived_counts[title] || 0
      total = active + archived

      puts "%-5s | %16d | %8d | %5d" % [title, active, archived, total]
    end

    puts "-" * 70
    puts "Total | %16d | %8d | %5d" % [
      active_counts.values.sum,
      archived_counts.values.sum,
      active_counts.values.sum + archived_counts.values.sum
    ]
  end
end
