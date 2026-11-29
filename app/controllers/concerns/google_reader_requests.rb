# frozen_string_literal: true

# How Google Reader API requests log in and pass params. Apps send the token
# from ClientLogin in an "Authorization: GoogleLogin auth=<token>" header.
module GoogleReaderRequests
  private

  def authenticate_user
    return if current_user

    render(plain: "Unauthorized\n", status: :unauthorized)
  end

  def current_user
    return @current_user if defined?(@current_user)

    @current_user = UserRepository.fetch_by_google_reader_token(header_token)
  end

  def header_token
    request.authorization.to_s[/\AGoogleLogin auth=(\S+)\z/, 1]
  end

  # Apps repeat some params once per value (i=1&i=2), which Rails' params
  # would collapse to the last one, so read them from the raw query and body.
  def repeated_param(name)
    [request.query_string, request.raw_post].flat_map do |query|
      Array(Rack::Utils.parse_query(query)[name])
    end
  end

  def render_ok_or_bad_request(succeeded)
    if succeeded
      render(plain: "OK")
    else
      render(plain: "Error\n", status: :bad_request)
    end
  end
end
