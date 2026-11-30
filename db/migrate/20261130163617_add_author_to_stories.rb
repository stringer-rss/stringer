# frozen_string_literal: true

class AddAuthorToStories < ActiveRecord::Migration[8.1]
  def change
    add_column(:stories, :author, :text)
  end
end
