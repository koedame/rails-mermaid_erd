require "spec_helper"
require "rake"
require "ferrum"
require "json"
require "base64"
require "tmpdir"

# The README promises that the generated file makes no network requests while
# it is viewed, so it can be opened offline and shared without telling anyone
# outside. A string search for CDN hostnames (see rake_task_spec.rb) cannot
# prove that: the bundled Mermaid calls fetch() from code that only runs when a
# diagram is drawn. These examples open the file in headless Chrome, draw a
# diagram, and look at every request the page actually made.
describe "generated viewer network traffic" do
  let(:output_path) { Rails.root.join("tmp/mermaid_erd_network_spec.html") }

  let(:schema) do
    {
      Models: [
        {
          TableName: "users", TableComment: "Registered users", ModelName: "User", IsModelExist: true,
          Columns: [
            {name: "id", type: :integer, key: "PK", comment: nil},
            {name: "name", type: :string, key: "", comment: "Display name"}
          ]
        },
        {
          TableName: "posts", TableComment: nil, ModelName: "Post", IsModelExist: true,
          Columns: [
            {name: "id", type: :integer, key: "PK", comment: nil},
            {name: "user_id", type: :integer, key: "FK", comment: nil}
          ]
        }
      ],
      Relations: [
        {LeftModelName: "User", LeftValue: "||", Line: "--", RightValue: "o{", RightModelName: "Post", Comment: "User has_many posts"}
      ]
    }
  end

  before(:all) do
    Rake::Task.define_task(:environment) unless Rake::Task.task_defined?(:environment)
    Rails.application.load_tasks unless Rake::Task.task_defined?("mermaid_erd")
    @browser = HeadlessBrowser.launch(
      # The dev container runs Chrome as root, which requires disabling the sandbox.
      # The examples find controls by their English labels, and the viewer picks
      # its language from the browser's.
      browser_options: {"no-sandbox" => nil, "lang" => "en-US"}
    )
  end

  after(:all) { @browser&.quit }

  before do
    FileUtils.mkdir_p(File.dirname(output_path))
    allow(RailsMermaidErd::Builder).to receive(:model_data).and_return(schema)
    allow(RailsMermaidErd.configuration).to receive(:result_path).and_return(output_path.relative_path_from(Rails.root).to_s)
    Rake::Task["mermaid_erd"].reenable
    Rake::Task["mermaid_erd"].invoke
    # Tall enough that the model list is not hidden behind the options.
    @browser.resize(width: 1280, height: 1200)
    @browser.go_to("about:blank")
    # Ferrum 0.22 split clear(:traffic) into clear_traffic and 1.0 removed it,
    # while Ruby versions that cannot take a newer Ferrum still resolve one without it.
    network = @browser.network
    network.respond_to?(:clear_traffic) ? network.clear_traffic : network.clear(:traffic)
  end

  after { FileUtils.rm_f(output_path) }

  def wait_until(what, seconds: 5)
    (seconds * 20).times do
      return if yield
      sleep 0.05
    end
    raise "timed out waiting for #{what}"
  end

  def drawn_text
    @browser.evaluate("[...document.querySelectorAll('#preview svg text, #preview svg foreignObject')].map((node) => node.textContent).join('\\n')")
  end

  def open_viewer(state = nil)
    hash = state ? "##{Base64.strict_encode64(JSON.generate(state))}" : ""
    @browser.go_to("file://#{output_path}#{hash}")
    wait_until("the viewer to mount") { @browser.evaluate("!!document.getElementById('app')?.hasAttribute('data-v-app')") }
  end

  def requested_urls
    @browser.network.traffic.map { |exchange| exchange.request.url }
  end

  def requests_outside_the_file
    requested_urls.reject { |url| url.start_with?("file:", "data:") }
  end

  context "when opening the viewer, picking a model and drawing it" do
    it "requests nothing except the file itself and data: URLs" do
      open_viewer
      @browser.at_css(".model-list input[type=checkbox][value=User]").click
      wait_until("the diagram to draw User") { drawn_text.include?("User") }

      expect(requested_urls).to include(start_with("file:"))
      expect(requests_outside_the_file).to eq([])
    end
  end

  context "when opening a link that draws two related models with every detail on" do
    it "requests nothing except the file itself and data: URLs" do
      open_viewer(
        selectModels: %w[User Post], isShowKey: true, isShowComment: true,
        isShowTableComment: true, isShowRelationComment: true
      )
      wait_until("the relation to draw") { drawn_text.include?("User has_many posts") }

      expect(requests_outside_the_file).to eq([])
    end
  end

  context "when a column or relationship comment contains an image tag" do
    let(:schema) do
      {
        Models: [
          {
            TableName: "users", TableComment: nil, ModelName: "User", IsModelExist: true,
            Columns: [
              {name: "id", type: :integer, key: "PK", comment: nil},
              {name: "name", type: :string, key: "", comment: "<img src=\"http://injected.invalid/column.png\">"}
            ]
          },
          {
            TableName: "posts", TableComment: nil, ModelName: "Post", IsModelExist: true,
            Columns: [
              {name: "id", type: :integer, key: "PK", comment: nil},
              {name: "user_id", type: :integer, key: "FK", comment: nil}
            ]
          }
        ],
        Relations: [
          {LeftModelName: "User", LeftValue: "||", Line: "--", RightValue: "o{", RightModelName: "Post", Comment: "<img src=\"http://injected.invalid/relation.png\">"}
        ]
      }
    end

    it "draws the comments as text without adding elements or requesting the image" do
      open_viewer(selectModels: %w[User Post], isShowKey: true, isShowComment: true, isShowRelationComment: true)
      wait_until("the diagram to draw User") { drawn_text.include?("User") }
      sleep 0.5

      expect(@browser.evaluate("document.querySelectorAll('#preview img, #preview svg img').length")).to eq(0)
      expect(requests_outside_the_file).to eq([])
    end

    it "keeps the markup readable as text, quotes included" do
      open_viewer(selectModels: %w[User Post], isShowKey: true, isShowComment: true, isShowRelationComment: true)
      wait_until("the diagram to draw User") { drawn_text.include?("User") }

      expect(drawn_text).to include(%(<img src="http://injected.invalid/column.png">))
      expect(drawn_text).to include(%(<img src="http://injected.invalid/relation.png">))
    end
  end

  context "when a column comment looks like Mermaid directive syntax" do
    let(:schema) do
      {
        Models: [
          {
            TableName: "users", TableComment: nil, ModelName: "User", IsModelExist: true,
            Columns: [
              {name: "id", type: :integer, key: "PK", comment: nil},
              {name: "name", type: :string, key: "", comment: "%%{init: {'htmlLabels': true}}%%"},
              {name: "bio", type: :string, key: "", comment: "<img src=\"http://injected.invalid/directive.png\">"}
            ]
          },
          {
            TableName: "posts", TableComment: nil, ModelName: "Post", IsModelExist: true,
            Columns: [{name: "id", type: :integer, key: "PK", comment: nil}]
          }
        ],
        Relations: [
          {LeftModelName: "User", LeftValue: "||", Line: "--", RightValue: "o{", RightModelName: "Post", Comment: ""}
        ]
      }
    end

    it "draws it as text without adding elements or requesting anything" do
      open_viewer(selectModels: %w[User Post], isShowKey: true, isShowComment: true)
      wait_until("the diagram to draw User") { drawn_text.include?("User") }
      sleep 0.5

      expect(@browser.evaluate("document.querySelectorAll('#preview img, #preview svg img, #preview foreignObject').length")).to eq(0)
      expect(requests_outside_the_file).to eq([])
    end
  end

  context "when copying the Mermaid code and saving the diagram as SVG and PNG" do
    let(:download_dir) { Dir.mktmpdir("mermaid_erd_network_downloads") }

    after { FileUtils.rm_rf(download_dir) }

    def click_button(label)
      @browser.css("button").find { |button| button.text.strip == label }.click
    end

    it "does all three and requests nothing except the file itself and data: URLs" do
      HeadlessBrowser.allow_clipboard(@browser)
      HeadlessBrowser.allow_downloads(@browser, download_dir)
      open_viewer(selectModels: %w[User Post])
      wait_until("the diagram to draw User") { drawn_text.include?("User") }

      click_button("Copy Mermaid Code")
      wait_until("the Mermaid code to be copied") do
        @browser.execute("navigator.clipboard.readText().then((text) => { window.copiedText = text })")
        @browser.evaluate("window.copiedText || ''").start_with?("erDiagram")
      end

      click_button("Download SVG File")
      wait_until("the SVG to be saved", seconds: 60) { HeadlessBrowser.downloaded?(download_dir, "mermaid_erd.svg") }

      click_button("Download PNG File")
      wait_until("the PNG to be saved", seconds: 60) { HeadlessBrowser.downloaded?(download_dir, "mermaid_erd.png") }

      expect(requests_outside_the_file).to eq([])
    end
  end

  context "when opening a link saved in snapshot mode" do
    it "requests nothing except the file itself and data: URLs" do
      open_viewer(selectModels: %w[User Post], isSnapshotMode: true)
      wait_until("the snapshot to be taken") { @browser.evaluate("(document.querySelector('img[alt=\"ERD snapshot\"]')?.src || '').startsWith('data:')") }

      expect(requests_outside_the_file).to eq([])
    end
  end
end
