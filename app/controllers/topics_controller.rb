class TopicsController < ApplicationController
  def index
    # Get all topics with their precomputed aggregates
    @topics = Topic.includes(:cfr_sections, :topic_snapshot_aggregate)

    # Get latest snapshot date for word counts
    @latest_snapshot_date = Snapshot.order(:snapshot_date).last&.snapshot_date || Date.today

    # Sorting
    @sort_column = params[:sort] || 'name'
    @sort_direction = params[:direction] || 'asc'

    case @sort_column
    when 'name'
      @topics = @topics.order("name #{@sort_direction}")
    when 'sections'
      # Count CFR sections via subquery
      @topics = @topics.left_joins(:cfr_sections)
                      .group('topics.id')
                      .order("COUNT(cfr_sections.id) #{@sort_direction}, topics.name ASC")
    when 'word_count'
      # Load all and sort in Ruby using latest snapshot
      topics_with_counts = @topics.to_a.map do |topic|
        [topic, topic.cfr_sections.any? ? topic.word_count_at(@latest_snapshot_date) : 0]
      end
      topics_with_counts.sort_by! { |_, count| @sort_direction == 'asc' ? count : -count }
      @topics = topics_with_counts.map(&:first)
    when 'growth'
      # Calculate growth from first to last snapshot
      topics_with_growth = @topics.to_a.map do |topic|
        snapshots = topic.topic_snapshots.order(:snapshot_date)
        growth = if snapshots.count >= 2
          first = snapshots.first.word_count
          last = snapshots.last.word_count
          first > 0 ? ((last - first).to_f / first * 100) : 0
        else
          0
        end
        [topic, growth]
      end
      topics_with_growth.sort_by! { |_, growth| @sort_direction == 'asc' ? growth : -growth }
      @topics = topics_with_growth.map(&:first)
    else
      @topics = @topics.order(:name)
    end
  end

  def show
    @topic = Topic.find(params[:id])

    # Get topic snapshots (precomputed word counts)
    @topic_snapshots = @topic.topic_snapshots.order(:snapshot_date)

    # Get date from params or default to most recent snapshot
    @as_of_date = if params[:date]
                    Date.parse(params[:date])
                  elsif @topic_snapshots.any?
                    @topic_snapshots.last.snapshot_date
                  else
                    Date.today
                  end

    # Get sections for this topic with their current versions
    @sections = @topic.cfr_sections
                     .includes(:cfr_part, :current_version)
                     .joins(:cfr_part)
                     .order("cfr_parts.title_number, cfr_parts.number, cfr_sections.number")
  end
end
