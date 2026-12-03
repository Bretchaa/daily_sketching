require "test_helper"

# Chrome 158+ rejects the "*" origin Capybara 3.40 sends to clear cookies between tests
# ("invalid argument: * is not a valid URL"). Fall back to clearing cookies through Selenium.
# Remove once a Capybara release handles newer Chrome.
module ChromeStorageResetCompat
  def execute_cdp(cmd, params = {})
    super
  rescue Selenium::WebDriver::Error::InvalidArgumentError
    raise unless cmd == "Storage.clearDataForOrigin"

    browser.manage.delete_all_cookies
  end
end
Capybara::Selenium::Driver::ChromeDriver.prepend(ChromeStorageResetCompat)

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  driven_by :selenium, using: :headless_chrome, screen_size: [ 1400, 1400 ]
end
