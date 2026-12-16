# frozen_string_literal: true

FactoryBot.define do
  factory(:push_subscription) do
    user
    sequence(:endpoint) { |n| "https://push.example.com/#{n}" }
    # Real keys, since the web-push gem encrypts messages with them.
    p256dh_key do
      key = OpenSSL::PKey::EC.generate("prime256v1").public_key.to_bn.to_s(2)
      Base64.urlsafe_encode64(key, padding: false)
    end
    auth_key { Base64.urlsafe_encode64(Random.bytes(16), padding: false) }
  end
end
