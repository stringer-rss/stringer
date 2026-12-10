# frozen_string_literal: true

class StoryRepository
  extend UrlHelpers

  def self.add(entry, feed)
    Story.create(
      feed:,
      title: extract_title(entry),
      author: extract_author(entry),
      permalink: extract_url(entry, feed),
      enclosure_url: safe_normalize_url(entry.try(:enclosure_url), feed.url),
      body: extract_content(entry),
      is_read: false,
      is_starred: false,
      published: entry.published || Time.now,
      entry_id: entry.id
    )
  end

  def self.update_from_entry(story, entry)
    feed = story.feed

    story.update!(
      title: extract_title(entry),
      author: extract_author(entry),
      permalink: extract_url(entry, feed),
      enclosure_url: safe_normalize_url(entry.try(:enclosure_url), feed.url),
      body: extract_content(entry)
    )
  end

  def self.fetch(id)
    Story.find(id)
  end

  def self.fetch_by_ids(ids)
    Story.where(id: ids)
  end

  def self.fetch_unread_by_timestamp(timestamp)
    timestamp = Time.at(timestamp.to_i)
    Story.where(stories: { created_at: ...timestamp }).where(is_read: false)
  end

  def self.fetch_unread_by_timestamp_and_group(timestamp, group_id)
    fetch_unread_by_timestamp(timestamp)
      .joins(:feed).where(feeds: { group_id: })
  end

  def self.fetch_unread_for_feed_by_timestamp(feed_id, timestamp)
    timestamp = Time.at(timestamp.to_i)
    Story
      .where(feed_id:)
      .where("created_at < ? AND is_read = ?", timestamp, false)
  end

  def self.existing_entry_ids(entry_ids, feed_id)
    Story.where(entry_id: entry_ids, feed_id:).pluck(:entry_id)
  end

  # Unread stories, in the order the user's settings ask for.
  def self.unread_for(user)
    order = user.stories_order
    user.group_stories ? unread_grouped_by_feed(order:) : unread(order:)
  end

  def self.in_group(stories, group_id)
    stories.where(feed_id: Feed.where(group_id:).select(:id))
  end

  def self.unread(order: "desc")
    Story.where(is_read: false)
         .order("published #{order}")
         .includes(feed: :usable_icon)
  end

  # Keeps each feed's stories adjacent, with the feeds that have the most
  # unread stories first. `feed_id` is the stable tie-break that holds a feed's
  # stories together; `order` controls the published direction within a feed.
  def self.unread_grouped_by_feed(order: "desc")
    Story.where(is_read: false)
         .order(Arel.sql("count(*) OVER (PARTITION BY feed_id) DESC"))
         .order(:feed_id)
         .order(published: order)
         .includes(feed: :usable_icon)
  end

  def self.unread_since_id(since_id)
    unread.where(Story.arel_table[:id].gt(since_id))
  end

  # Stories for the Google Reader API. `fetched` is a range of times compared
  # against when Stringer fetched each story, so a sync that asks for anything
  # newer than its last run doesn't miss old posts fetched since.
  def self.stream(group_id: nil, fetched: nil, **conditions)
    stories = Story.where(conditions)
    stories = stories.where(created_at: fetched) if fetched
    group_id ? in_group(stories, group_id) : stories
  end

  # One page of stories in id order, which is the order Stringer fetched them.
  # `after_id` is the previous page's last story, which stays a stable place
  # to continue from as new stories arrive.
  def self.page_by_id(stories, order:, after_id:, limit:)
    stories = stories.order(id: order).limit(limit)
    return stories unless after_id

    id = Story.arel_table[:id]
    stories.where(order == :asc ? id.gt(after_id) : id.lt(after_id))
  end

  # [feed_id, unread count, newest fetch time] for each feed with unread
  # stories.
  def self.unread_counts_by_feed(stories)
    stories.unread.group(:feed_id).pluck(
      :feed_id,
      Arel.sql("count(*)"),
      Arel.sql("max(stories.created_at)")
    )
  end

  def self.update_all(stories, changes)
    stories.update_all(changes)
  end

  def self.feed(feed_id)
    Story.where(feed_id:).order(published: :desc).includes(feed: :usable_icon)
  end

  def self.read(page = 1, query: nil)
    title_matching(Story.where(is_read: true), query)
      .includes(feed: :usable_icon)
      .order(published: :desc).page(page).per_page(20)
  end

  def self.starred(page = 1, query: nil)
    title_matching(Story.where(is_starred: true), query)
      .includes(feed: :usable_icon)
      .order(published: :desc).page(page).per_page(20)
  end

  # Case-insensitive match anywhere in the title. `%` and `_` in the query
  # match themselves rather than acting as wildcards.
  def self.title_matching(stories, query)
    return stories if query.blank?

    pattern = "%#{Story.sanitize_sql_like(query)}%"
    stories.where(Story.arel_table[:title].matches(pattern))
  end

  def self.all_starred
    Story.where(is_starred: true).order(published: :desc)
  end

  def self.unstarred_read_stories_older_than(num_days)
    Story.where(is_read: true, is_starred: false)
         .where(published: ..num_days.days.ago)
  end

  def self.read_count
    Story.where(is_read: true).count
  end

  def self.extract_url(entry, feed)
    safe_normalize_url(entry.url, feed.url) ||
      safe_normalize_url(entry.try(:enclosure_url), feed.url)
  end

  def self.extract_content(entry)
    sanitized_content = ""

    content = entry.content || entry.summary
    sanitized_content = ContentSanitizer.call(content) if content

    if entry.url.present?
      expand_absolute_urls(sanitized_content, entry.url)
    else
      sanitized_content
    end
  end

  def self.extract_title(entry)
    return ContentSanitizer.call(entry.title) if entry.title.present?
    return ContentSanitizer.call(entry.summary) if entry.summary.present?

    "There isn't a title for this story"
  end

  # Plain text, since some feeds put markup or extra spaces in the author.
  # Nil when the feed doesn't say.
  def self.extract_author(entry)
    author = entry.try(:author)
    return if author.blank?

    Loofah.fragment(author).text(encode_special_chars: false).squish.presence
  end

  def self.samples
    [
      SampleStory.new(
        "Darin' Fireballs",
        "Why you should trade your firstborn for a Retina iPad"
      ),
      SampleStory.new(
        "TechKrunch",
        "SugarGlidr raises $1.2M Series A for Social Network for Photo Filters"
      ),
      SampleStory.new("Lambda Da Ultimate", "Flimsy types are the new hotness")
    ]
  end
end
