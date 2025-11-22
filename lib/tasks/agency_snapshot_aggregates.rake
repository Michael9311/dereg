namespace :agencies do
  desc "Compute agency snapshot aggregates for efficient sparkline charts"
  task compute_aggregates: :environment do
    puts "Computing agency snapshot aggregates..."

    agencies_with_snapshots = Agency.joins(:agency_snapshots).distinct

    agencies_with_snapshots.find_each do |agency|
      # Get all snapshots for this agency, ordered by date
      all_snapshots = agency.agency_snapshots.order(:snapshot_date).to_a

      next if all_snapshots.empty?

      # Sample to approximately 32 quarterly points
      sampled = []
      if all_snapshots.length <= 32
        sampled = all_snapshots
      else
        sample_rate = (all_snapshots.length / 32.0).ceil

        all_snapshots.each_with_index do |snapshot, index|
          sampled << snapshot if index % sample_rate == 0
        end

        # Always include the last point
        sampled << all_snapshots.last unless sampled.last == all_snapshots.last
      end

      # Convert to JSON-friendly format
      sampled_data = sampled.map do |snapshot|
        {
          date: snapshot.snapshot_date.strftime("%b %d, %Y"),
          word_count: snapshot.word_count,
          quarter: "Q#{(snapshot.snapshot_date.month - 1) / 3 + 1} #{snapshot.snapshot_date.year}"
        }
      end

      # Create or update the aggregate
      aggregate = agency.agency_snapshot_aggregate || agency.build_agency_snapshot_aggregate
      aggregate.sampled_snapshots = sampled_data
      aggregate.save!

      puts "  ✓ #{agency.display_name || agency.name}: #{sampled_data.length} sampled points"
    end

    puts "\nDone! Computed aggregates for #{agencies_with_snapshots.count} agencies."
  end
end
