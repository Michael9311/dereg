class ComputeAgencySnapshotsJob < ApplicationJob
  queue_as :default

  def perform(agency_id, snapshot_dates)
    agency = Agency.find(agency_id)

    puts "Processing snapshots for agency: #{agency.name}"

    agency_snapshots = []
    created_count = 0
    updated_count = 0
    skipped_count = 0

    snapshot_dates.each do |date_string|
      date = Date.parse(date_string)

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
        created_count += 1
      elsif snapshot.word_count != word_count
        updated_count += 1
      else
        skipped_count += 1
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

    puts "  ✓ #{agency.name}: Processed #{agency_snapshots.count} snapshots (created: #{created_count}, updated: #{updated_count}, skipped: #{skipped_count})"
  end
end
