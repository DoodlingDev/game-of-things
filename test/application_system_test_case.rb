require "test_helper"

# Chrome 159 rejects Capybara's `Storage.clearDataForOrigin` CDP call with
# origin "*" ("* is not a valid URL"), which breaks reset! between tests.
# Fall back to clearing cookies the old way for that one command.
module Chrome159CdpWorkaround
  private def execute_cdp(cmd, params = {})
    super
  rescue Selenium::WebDriver::Error::InvalidArgumentError
    raise unless cmd == "Storage.clearDataForOrigin"
    execute_cdp("Network.clearBrowserCookies")
  end
end
Capybara::Selenium::Driver::ChromeDriver.prepend(Chrome159CdpWorkaround)

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  driven_by :selenium, using: :headless_chrome, screen_size: [1400, 1200] do |options|
    # Headless Chrome throttles JS in backgrounded windows, which can delay
    # Action Cable delivery to tabs that aren't frontmost (Capybara keeps
    # other sessions' tabs in the background).
    options.add_argument "--disable-background-timer-throttling"
    options.add_argument "--disable-backgrounding-occluded-windows"
    options.add_argument "--disable-renderer-backgrounding"
    options.add_argument "--disable-features=IntensiveWakeUpThrottling,CalculateNativeWinOcclusion"
  end

  Capybara.default_max_wait_time = 5

  # Real browsers need real delivery: swap Action Cable's pubsub to the
  # in-process async adapter so broadcasts reach WebSocket connections.
  # (Integration tests keep the recording-only test adapter.)
  setup do
    server = ActionCable.server
    @original_pubsub = server.instance_variable_get(:@pubsub)
    server.instance_variable_set(:@pubsub, ActionCable::SubscriptionAdapter::Async.new(server))
  end

  teardown do
    ActionCable.server.instance_variable_set(:@pubsub, @original_pubsub)
  end
end