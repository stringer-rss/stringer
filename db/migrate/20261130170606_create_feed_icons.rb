# frozen_string_literal: true

# Each feed's site icon, kept in the database so Stringer needs no file
# storage. A row without data records a failed lookup, so it isn't retried
# on every fetch.
class CreateFeedIcons < ActiveRecord::Migration[8.1]
  def change
    create_table(:feed_icons) do |t|
      t.references(
        :feed,
        type: :integer,
        null: false,
        index: { unique: true },
        foreign_key: { on_delete: :cascade }
      )
      t.string(:content_type)
      t.binary(:data)
      t.datetime(:fetched_at, null: false)
      t.timestamps
    end
  end
end
