# frozen_string_literal: true

# The Google Reader API endpoints apps use to manage feeds and groups: add,
# edit and remove feeds, export and import OPML, and rename or delete groups.
class GoogleReaderSubscriptionsController < ApplicationController
  include GoogleReaderRequests

  skip_before_action :complete_setup
  skip_forgery_protection

  def quick_add
    added = GoogleReaderAPI::QuickAdd.call(params[:quickadd], authorization)

    render(json: added)
  end

  def subscription_edit
    edited = GoogleReaderAPI::SubscriptionEdit.call(
      params,
      repeated_param("s"),
      authorization
    )

    render_ok_or_bad_request(edited)
  end

  def subscription_export
    xml = Feed::ExportToOpml.call(authorization.scope(FeedRepository.list))

    send_data(
      xml,
      type: "application/xml",
      disposition: "attachment",
      filename: "stringer.opml"
    )
  end

  # The OPML file is the whole request body.
  def subscription_import
    imported =
      GoogleReaderAPI::SubscriptionImport.call(request.raw_post, authorization)

    render_ok_or_bad_request(imported)
  end

  def rename_tag
    renamed =
      GoogleReaderAPI::RenameTag.call(params[:s], params[:dest], authorization)

    render_ok_or_bad_request(renamed)
  end

  def disable_tag
    disabled = GoogleReaderAPI::DisableTag.call(params[:s], authorization)

    render_ok_or_bad_request(disabled)
  end
end
