# frozen_string_literal: true

require "puma"
require "puma/server"

RSpec.describe "service worker" do
  # Runs the app on its own port for the block, so that the spec can go offline
  # afterwards. Browsers tie service workers to a port, so this also keeps the
  # worker away from other specs.
  def with_app_server
    host = Capybara.server_host
    log_writer = Puma::LogWriter.null
    server = Puma::Server.new(Rails.application, nil, { log_writer: })
    server.add_tcp_listener(host, 0)
    server.run

    yield("http://#{host}:#{server.connected_ports.first}/")
  ensure
    server&.stop(true)
  end

  # Times out if the worker fails to install.
  def wait_for_service_worker
    page.evaluate_async_script(<<~JS)
      const done = arguments[0];
      navigator.serviceWorker.ready.then(() => done(true));
    JS
  end

  def install_service_worker(url)
    login_as(default_user)
    with_service_worker { visit(url) }
    expect(page).to have_text("RSS Zero")
    wait_for_service_worker
  end

  it "shows the offline page when the server can't be reached" do
    url = with_app_server { |url| url.tap { install_service_worker(url) } }

    visit(url, accessible: false)

    expect(page).to have_text("You're offline")
  end
end
