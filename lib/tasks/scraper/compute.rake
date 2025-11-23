namespace :scraper do
  desc "Backfill delta fields for all snapshots"
  task compute_snapshot_deltas: :environment do
    puts "=" * 60
    puts "Computing Snapshot Deltas"
    puts "=" * 60
    puts

    titles = Snapshot.distinct.pluck(:title).sort
    total_updated = 0

    titles.each do |title|
      snapshots = Snapshot.where(title: title).order(:snapshot_date)
      first_snapshot = snapshots.first

      puts "Processing Title #{title} (#{snapshots.count} snapshots)..."

      snapshots.each_with_index do |snapshot, index|
        previous_snapshot = (index > 0) ? snapshots[index - 1] : nil

        word_delta_from_previous = previous_snapshot ?
          (snapshot.word_count - previous_snapshot.word_count) : 0

        word_delta_from_first = (snapshot == first_snapshot) ?
          0 : (snapshot.word_count - first_snapshot.word_count)

        char_delta_from_previous = previous_snapshot ?
          (snapshot.character_count - previous_snapshot.character_count) : 0

        char_delta_from_first = (snapshot == first_snapshot) ?
          0 : (snapshot.character_count - first_snapshot.character_count)

        snapshot.update!(
          word_count_delta_from_previous: word_delta_from_previous,
          word_count_delta_from_first: word_delta_from_first,
          character_count_delta_from_previous: char_delta_from_previous,
          character_count_delta_from_first: char_delta_from_first
        )

        total_updated += 1
        puts "  ✓ #{snapshot.snapshot_date}: Δ from previous: #{(word_delta_from_previous >= 0) ? "+" : ""}#{word_delta_from_previous}, Δ from first: #{(word_delta_from_first >= 0) ? "+" : ""}#{word_delta_from_first}"
      end
      puts
    end

    puts "=" * 60
    puts "✓ Backfill complete!"
    puts "  Total snapshots updated: #{total_updated}"
    puts "=" * 60
  end
end
