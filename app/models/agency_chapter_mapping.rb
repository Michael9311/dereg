# == Schema Information
#
# Table name: agency_chapter_mappings
#
#  id             :integer          not null, primary key
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#  agency_id      :integer          not null
#  cfr_chapter_id :integer          not null
#
# Indexes
#
#  index_agency_chapter_mappings_on_agency_and_chapter  (agency_id,cfr_chapter_id) UNIQUE
#  index_agency_chapter_mappings_on_agency_id           (agency_id)
#  index_agency_chapter_mappings_on_cfr_chapter_id      (cfr_chapter_id)
#
# Foreign Keys
#
#  agency_id       (agency_id => agencies.id)
#  cfr_chapter_id  (cfr_chapter_id => cfr_chapters.id)
#
class AgencyChapterMapping < ApplicationRecord
  belongs_to :agency
  belongs_to :cfr_chapter

  validates :agency_id, uniqueness: { scope: :cfr_chapter_id }
end
