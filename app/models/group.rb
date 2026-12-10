# frozen_string_literal: true

class Group < ApplicationRecord
  UNGROUPED = Group.new(id: 0, name: "Ungrouped")

  belongs_to :user
  has_many :feeds

  normalizes :name, with: ->(name) { name.strip }

  validates :name, presence: true, uniqueness: { scope: :user_id }
  validates :user_id, presence: true

  def as_fever_json
    { id:, title: name }
  end
end
