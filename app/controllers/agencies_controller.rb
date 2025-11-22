class AgenciesController < ApplicationController
  def index
    # Get all parent agencies (top-level) with their child agencies and precomputed aggregates
    @parent_agencies = Agency.where(parent_agency_id: nil)
                             .includes(:child_agencies, :cfr_chapters, :agency_snapshot_aggregate)

    # Get latest snapshot date for word counts
    @latest_snapshot_date = Snapshot.order(:snapshot_date).last&.snapshot_date || Date.today

    # Sorting
    @sort_column = params[:sort] || 'sortable_name'
    @sort_direction = params[:direction] || 'asc'

    case @sort_column
    when 'name'
      @parent_agencies = @parent_agencies.order("sortable_name #{@sort_direction}")
    when 'acronym'
      @parent_agencies = @parent_agencies.order("short_name #{@sort_direction} NULLS LAST, sortable_name ASC")
    when 'chapters'
      # Count CFR chapters via subquery
      @parent_agencies = @parent_agencies.left_joins(:cfr_chapters)
                                        .group('agencies.id')
                                        .order("COUNT(cfr_chapters.id) #{@sort_direction}, agencies.sortable_name ASC")
    when 'sub_agencies'
      # Count child agencies via subquery
      @parent_agencies = @parent_agencies.left_joins(:child_agencies)
                                        .group('agencies.id')
                                        .order("COUNT(child_agencies_agencies.id) #{@sort_direction}, agencies.sortable_name ASC")
    when 'word_count'
      # This is trickier - we need to compute word counts for sorting
      # For now, we'll load all and sort in Ruby
      agencies_with_counts = @parent_agencies.to_a.map do |agency|
        [agency, agency.cfr_chapters.any? ? agency.word_count_at(@latest_snapshot_date) : 0]
      end
      agencies_with_counts.sort_by! { |_, count| @sort_direction == 'asc' ? count : -count }
      @parent_agencies = agencies_with_counts.map(&:first)
    else
      @parent_agencies = @parent_agencies.order(:sortable_name)
    end
  end

  def show
    @agency = Agency.find(params[:id])

    # Get agency snapshots (precomputed word counts)
    @agency_snapshots = @agency.agency_snapshots.order(:snapshot_date)

    # Get date from params or default to most recent snapshot
    @as_of_date = if params[:date]
                    Date.parse(params[:date])
                  elsif @agency_snapshots.any?
                    @agency_snapshots.last.snapshot_date
                  else
                    Date.today
                  end

    # Get chapters for this agency
    @chapters = @agency.cfr_chapters
                      .includes(:cfr_title, :chapter_versions)
                      .order("cfr_titles.number, cfr_chapters.number")
  end
end
