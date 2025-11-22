# == Schema Information
#
# Table name: content_versions
#
#  id             :integer          not null, primary key
#  amendment_date :date
#  date           :date
#  identifier     :string
#  issue_date     :date
#  name           :string
#  part           :string
#  removed        :boolean
#  subpart        :string
#  substantive    :boolean
#  title          :string
#  version_type   :string
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#
# Indexes
#
#  index_content_versions_on_date                   (date)
#  index_content_versions_on_part                   (part)
#  index_content_versions_on_title                  (title)
#  index_content_versions_on_title_part_identifier  (title,part,identifier)
#  index_content_versions_uniqueness                (title,part,identifier,date,issue_date) UNIQUE
#
class ContentVersion < ApplicationRecord
  validates :identifier, presence: true
  validates :title, presence: true
  validates :part, presence: true
  validates :date, presence: true

  scope :by_title, ->(title) { where(title: title) }
  scope :by_part, ->(part) { where(part: part) }
  scope :substantive_only, -> { where(substantive: true) }
  scope :active, -> { where(removed: false) }
end
