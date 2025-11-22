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
require "test_helper"

class ContentVersionTest < ActiveSupport::TestCase
  test "should require identifier" do
    version = ContentVersion.new(title: "1", part: "1", date: Date.today)
    assert_not version.valid?
    assert_includes version.errors[:identifier], "can't be blank"
  end

  test "should require title" do
    version = ContentVersion.new(identifier: "§ 1.1", part: "1", date: Date.today)
    assert_not version.valid?
    assert_includes version.errors[:title], "can't be blank"
  end

  test "should require part" do
    version = ContentVersion.new(identifier: "§ 1.1", title: "1", date: Date.today)
    assert_not version.valid?
    assert_includes version.errors[:part], "can't be blank"
  end

  test "should require date" do
    version = ContentVersion.new(identifier: "§ 1.1", title: "1", part: "1")
    assert_not version.valid?
    assert_includes version.errors[:date], "can't be blank"
  end

  test "should create valid content version" do
    version = ContentVersion.new(
      identifier: "§ 1.1",
      title: "1",
      part: "1",
      date: Date.today,
      name: "Test Section",
      version_type: "section",
      substantive: false,
      removed: false
    )
    assert version.valid?
  end

  test "should scope by_title" do
    version1 = ContentVersion.create!(identifier: "§ 1.1", title: "1", part: "1", date: Date.today)
    version2 = ContentVersion.create!(identifier: "§ 2.1", title: "2", part: "1", date: Date.today)

    assert_equal [ version1 ], ContentVersion.by_title("1").to_a
  end

  test "should scope by_part" do
    version1 = ContentVersion.create!(identifier: "§ 1.1", title: "1", part: "1", date: Date.today)
    version2 = ContentVersion.create!(identifier: "§ 2.1", title: "1", part: "2", date: Date.today)

    assert_equal [ version1 ], ContentVersion.by_part("1").to_a
  end

  test "should scope substantive_only" do
    version1 = ContentVersion.create!(identifier: "§ 1.1", title: "1", part: "1", date: Date.today, substantive: true)
    version2 = ContentVersion.create!(identifier: "§ 1.2", title: "1", part: "1", date: Date.today, substantive: false)

    assert_equal [ version1 ], ContentVersion.substantive_only.to_a
  end

  test "should scope active" do
    version1 = ContentVersion.create!(identifier: "§ 1.1", title: "1", part: "1", date: Date.today, removed: false)
    version2 = ContentVersion.create!(identifier: "§ 1.2", title: "1", part: "1", date: Date.today, removed: true)

    assert_equal [ version1 ], ContentVersion.active.to_a
  end
end
