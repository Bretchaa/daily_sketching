require "test_helper"

# Chrome 158+ rejects the "*" origin Capybara 3.40 sends to clear cookies between tests
# ("invalid argument: * is not a valid URL"). Clear every site's cookies with Chrome's own
# command instead (works on any Chrome, and whatever page is open, unlike Selenium's
# delete_all_cookies which only clears the current page's site).
# Remove once a Capybara release handles newer Chrome.
module ChromeStorageResetCompat
  def execute_cdp(cmd, params = {})
    return super("Network.clearBrowserCookies") if cmd == "Storage.clearDataForOrigin"

    super
  end
end
Capybara::Selenium::Driver::ChromeDriver.prepend(ChromeStorageResetCompat)

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  driven_by :selenium, using: :headless_chrome, screen_size: [ 1400, 1400 ]
end
