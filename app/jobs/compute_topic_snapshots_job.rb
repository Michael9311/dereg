class ComputeTopicSnapshotsJob < ApplicationJob
  queue_as :default

  def perform(topic_id, snapshot_dates)
    topic = Topic.find(topic_id)

    puts "Processing snapshots for topic: #{topic.name}"

    topic_snapshots = []
    created_count = 0
    updated_count = 0
    skipped_count = 0

    snapshot_dates.each do |date_string|
      date = Date.parse(date_string)

      # Compute word count for this topic on this date
      word_count = topic.total_word_count_at(date)

      # Skip if zero (topic had no data at this point)
      next if word_count == 0

      # Find or initialize the snapshot
      snapshot = TopicSnapshot.find_or_initialize_by(
        topic: topic,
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
      topic_snapshots << snapshot
    end

    # Compute deltas for this topic
    topic_snapshots.sort_by!(&:snapshot_date)
    first_count = topic_snapshots.first&.word_count || 0

    topic_snapshots.each_with_index do |snapshot, index|
      previous_count = index > 0 ? topic_snapshots[index - 1].word_count : snapshot.word_count

      snapshot.word_count_delta_from_previous = snapshot.word_count - previous_count
      snapshot.word_count_delta_from_first = snapshot.word_count - first_count
    end

    # Save snapshots
    topic_snapshots.each(&:save!)

    puts "  ✓ #{topic.name}: Processed #{topic_snapshots.count} snapshots (created: #{created_count}, updated: #{updated_count}, skipped: #{skipped_count})"
  end
end
