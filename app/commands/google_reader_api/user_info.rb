# frozen_string_literal: true

module GoogleReaderAPI::UserInfo
  def self.call(user)
    {
      userId: user.id.to_s,
      userName: user.username,
      userProfileId: user.id.to_s,
      userEmail: ""
    }
  end
end
