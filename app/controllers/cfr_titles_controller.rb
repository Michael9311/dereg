class CfrTitlesController < ApplicationController
  def index
    @titles = CfrTitle.all.order(:number)
  end

  def show
    @title = CfrTitle.find_by!(number: params[:id])

    # Get available snapshot dates for this title
    @snapshot_dates = Snapshot.where(title: @title.number)
                               .select(:snapshot_date)
                               .distinct
                               .order(:snapshot_date)
                               .pluck(:snapshot_date)

    # Get date from params or default to most recent snapshot
    @as_of_date = if params[:date]
                    Date.parse(params[:date])
                  elsif @snapshot_dates.any?
                    @snapshot_dates.last
                  else
                    Date.today
                  end

    @title_version = @title.version_at(@as_of_date)

    # Load the hierarchy for this title on the selected date
    @chapters = @title.chapters.includes(:chapter_versions, :parts).order(:number)
  end
end
