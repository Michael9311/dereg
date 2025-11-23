namespace :agencies do
  desc "Compute agency snapshots from existing title snapshots (enqueues jobs for parallel processing). Usage: bin/rails agencies:compute_snapshots[agency_id]"
  task :compute_snapshots, [:agency_id] => :environment do |t, args|
    puts "=" * 60
    puts "ENQUEUING AGENCY SNAPSHOT COMPUTATION JOBS"
    puts "=" * 60

    # Get all unique snapshot dates across all titles
    snapshot_dates = Snapshot.select(:snapshot_date)
                            .distinct
                            .order(:snapshot_date)
                            .pluck(:snapshot_date)

    puts "Found #{snapshot_dates.count} unique snapshot dates"
    puts ""

    # Get agencies based on optional filter
    if args[:agency_id].present?
      agency = Agency.find(args[:agency_id])
      agencies_with_chapters = Agency.where(id: agency.id).joins(:cfr_chapters).distinct
      puts "Processing single agency: #{agency.name}"
    else
      # Get all agencies with CFR chapters
      agencies_with_chapters = Agency.joins(:cfr_chapters).distinct
      puts "Enqueuing jobs for #{agencies_with_chapters.count} agencies..."
    end
    puts ""

    # Convert dates to strings for JSON serialization in jobs
    date_strings = snapshot_dates.map(&:to_s)

    # Enqueue one job per agency
    agencies_with_chapters.find_each do |agency|
      ComputeAgencySnapshotsJob.perform_later(agency.id, date_strings)
      puts "  ✓ Enqueued job for: #{agency.name}"
    end

    puts "\n" + "=" * 60
    puts "JOBS ENQUEUED"
    puts "=" * 60
    puts "Total jobs: #{agencies_with_chapters.count}"
    puts "Run 'bin/jobs' to start processing (can run multiple workers for parallelization)"
    puts ""
    puts "To process inline without jobs, use:"
    puts "  bin/rails agencies:compute_snapshots_inline#{args[:agency_id].present? ? "[#{args[:agency_id]}]" : ''}"
  end

  desc "Compute agency snapshots inline (without jobs, for testing). Usage: bin/rails agencies:compute_snapshots_inline[agency_id]"
  task :compute_snapshots_inline, [:agency_id] => :environment do |t, args|
    puts "=" * 60
    puts "COMPUTING AGENCY SNAPSHOTS (INLINE)"
    puts "=" * 60

    # Get all unique snapshot dates across all titles
    snapshot_dates = Snapshot.select(:snapshot_date)
                            .distinct
                            .order(:snapshot_date)
                            .pluck(:snapshot_date)

    puts "Found #{snapshot_dates.count} unique snapshot dates"
    puts ""

    # Get agencies based on optional filter
    if args[:agency_id].present?
      agency = Agency.find(args[:agency_id])
      agencies_with_chapters = Agency.where(id: agency.id).joins(:cfr_chapters).distinct
      puts "Processing single agency: #{agency.name}"
    else
      # Get all agencies with CFR chapters
      agencies_with_chapters = Agency.joins(:cfr_chapters).distinct
      puts "Processing #{agencies_with_chapters.count} agencies with CFR chapters..."
    end
    puts ""

    total_created = 0
    total_updated = 0
    total_skipped = 0

    agencies_with_chapters.find_each do |agency|
      puts "Agency: #{agency.name}"

      agency_snapshots = []

      snapshot_dates.each do |date|
        # Compute word count for this agency on this date
        word_count = agency.word_count_at(date)

        # Skip if zero (agency had no data at this point)
        next if word_count == 0

        # Find or initialize the snapshot
        snapshot = AgencySnapshot.find_or_initialize_by(
          agency: agency,
          snapshot_date: date
        )

        if snapshot.new_record?
          total_created += 1
        elsif snapshot.word_count != word_count
          total_updated += 1
        else
          total_skipped += 1
        end

        snapshot.word_count = word_count
        # Note: character_count could be computed similarly if needed
        agency_snapshots << snapshot
      end

      # Compute deltas for this agency
      agency_snapshots.sort_by!(&:snapshot_date)
      first_count = agency_snapshots.first&.word_count || 0

      agency_snapshots.each_with_index do |snapshot, index|
        previous_count = index > 0 ? agency_snapshots[index - 1].word_count : snapshot.word_count

        snapshot.word_count_delta_from_previous = snapshot.word_count - previous_count
        snapshot.word_count_delta_from_first = snapshot.word_count - first_count
      end

      # Save snapshots
      agency_snapshots.each(&:save!)

      puts "  ✓ Processed #{agency_snapshots.count} snapshots"
    end

    puts "\n" + "=" * 60
    puts "COMPUTATION COMPLETE"
    puts "=" * 60
    puts "Created: #{total_created}"
    puts "Updated: #{total_updated}"
    puts "Skipped: #{total_skipped}"
    puts "Total agency snapshots in DB: #{AgencySnapshot.count}"
  end
end
