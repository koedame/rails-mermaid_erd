require "ferrum"

# Starts the headless Chrome the viewer specs drive. Every viewer spec file
# launches its own browser, so the launch lives here once.
module HeadlessBrowser
  def self.launch(**options)
    Ferrum::Browser.new(timeout: 20, process_timeout: 30, **options)
  rescue Ferrum::ProcessTimeoutError => e
    # Ferrum keeps what Chrome printed on the error but leaves it out of the message.
    warn "Chrome printed this before the launch timed out:\n#{e.output}"
    raise
  end

  def self.allow_downloads(browser, dir)
    browser.page.command("Browser.setDownloadBehavior", behavior: "allow", downloadPath: dir, **context_of(browser))
  end

  def self.allow_clipboard(browser)
    browser.page.command("Browser.grantPermissions", permissions: %w[clipboardReadWrite clipboardSanitizedWrite], **context_of(browser))
  end

  def self.downloaded?(dir, name)
    path = File.join(dir, name)
    File.exist?(path) && File.size(path) > 0 && Dir[File.join(dir, "*.crdownload")].empty?
  end

  def self.context_of(browser)
    id = browser.page.context_id
    id ? {browserContextId: id} : {}
  end
  private_class_method :context_of
end
