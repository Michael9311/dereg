module AgenciesHelper
  def agency_sort_link(column, label, current_sort, current_direction)
    direction = (current_sort == column && current_direction == 'asc') ? 'desc' : 'asc'
    arrow = if current_sort == column
              current_direction == 'asc' ? ' ↑' : ' ↓'
            else
              ''
            end
    link_to "#{label}#{arrow}".html_safe,
            agencies_path(sort: column, direction: direction),
            class: "text-xs font-medium text-gray-500 uppercase tracking-wider hover:text-gray-700"
  end
end
