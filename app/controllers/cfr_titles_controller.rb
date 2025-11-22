class CfrTitlesController < ApplicationController
  def index
    @titles = CfrTitle.all.order(:number)
  end

  def show
    @title = CfrTitle.find_by!(number: params[:id])

    # Get available snapshot dates and word counts for this title
    @snapshots = Snapshot.where(title: @title.number)
                         .select(:snapshot_date, :word_count, :character_count,
                                :word_count_delta_from_previous, :word_count_delta_from_first,
                                :character_count_delta_from_previous, :character_count_delta_from_first)
                         .order(:snapshot_date)

    @snapshot_dates = @snapshots.pluck(:snapshot_date)

    # Get date from params or default to most recent snapshot
    @as_of_date = if params[:date]
                    Date.parse(params[:date])
                  elsif @snapshot_dates.any?
                    @snapshot_dates.last
                  else
                    Date.today
                  end

    @title_version = @title.version_at(@as_of_date)

    # Just load structure for counts - no full text content
    @chapters = @title.chapters
                      .includes(:chapter_versions, parts: [:part_versions])
                      .order(:number)
  end

  def show_with_text
    @title = CfrTitle.find_by!(number: params[:id])

    # Get available snapshot dates
    @snapshots = Snapshot.where(title: @title.number)
                         .select(:snapshot_date, :word_count, :character_count,
                                :word_count_delta_from_previous, :word_count_delta_from_first,
                                :character_count_delta_from_previous, :character_count_delta_from_first)
                         .order(:snapshot_date)

    @snapshot_dates = @snapshots.pluck(:snapshot_date)

    # Get date from params or default to most recent snapshot
    @as_of_date = if params[:date]
                    Date.parse(params[:date])
                  elsif @snapshot_dates.any?
                    @snapshot_dates.last
                  else
                    Date.today
                  end

    @title_version = @title.version_at(@as_of_date)

    # Load full hierarchy with text content
    @chapters = @title.chapters
                      .includes(
                        :chapter_versions,
                        parts: [
                          :part_versions,
                          { sections: :section_versions },
                          { appendixes: :appendix_versions }
                        ]
                      )
                      .order(:number)
  end
end
