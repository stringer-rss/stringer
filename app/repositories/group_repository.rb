# frozen_string_literal: true

class GroupRepository
  def self.list
    Group.order(Group.arel_table[:name].lower)
  end

  def self.fetch(id)
    Group.find(id)
  end

  # Returns false when the name is blank or taken.
  def self.create(user, name)
    user.groups.create!(name:)
    true
  rescue ActiveRecord::RecordInvalid
    false
  end

  def self.find_or_create(user, name)
    user.groups.find_or_create_by!(name:)
  end

  # Returns false when the name is taken.
  def self.rename(group, name)
    group.update!(name:)
    true
  rescue ActiveRecord::RecordInvalid
    false
  end

  # Deletes the group and leaves its feeds ungrouped.
  def self.delete(group)
    Group.transaction do
      group.feeds.update_all(group_id: nil)
      group.destroy!
    end
  end
end
