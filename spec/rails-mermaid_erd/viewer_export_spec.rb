require "spec_helper"
require "rake"
require "ferrum"
require "json"
require "base64"
require "tmpdir"

describe "generated viewer exports" do
  let(:output_path) { Rails.root.join("tmp/mermaid_erd_export_spec.html") }
  let(:download_dir) { Dir.mktmpdir("mermaid_erd_downloads") }

  def model(name, column_count: 3, column_name_length: 0)
    columns = Array.new(column_count) { |index| {name: "column_#{index}".ljust(column_name_length, "x"), type: :string, key: "", comment: nil} }
    {
      TableName: name.downcase.pluralize, TableComment: nil, ModelName: name, IsModelExist: true,
      Columns: [{name: "id", type: :integer, key: "PK", comment: nil}] + columns
    }
  end

  let(:schema) do
    {
      Models: [model("User"), model("Post")],
      Relations: [
        {LeftModelName: "User", LeftValue: "||", Line: "--", RightValue: "o{", RightModelName: "Post", Comment: "User has_many posts"}
      ]
    }
  end

  before(:all) do
    Rake::Task.define_task(:environment) unless Rake::Task.task_defined?(:environment)
    Rails.application.load_tasks unless Rake::Task.task_defined?("mermaid_erd")
    @browser = HeadlessBrowser.launch(
      timeout: 180,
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
    @browser.resize(width: 1280, height: 1200)
    @browser.go_to("about:blank")
    page = @browser.page
    context = page.context_id ? {browserContextId: page.context_id} : {}
    page.command("Browser.setDownloadBehavior", behavior: "allow", downloadPath: download_dir, **context)
  end

  after do
    FileUtils.rm_f(output_path)
    FileUtils.rm_rf(download_dir)
  end

  def wait_until(what, seconds: 180)
    (seconds * 20).times do
      return if yield
      sleep 0.05
    end
    raise "timed out waiting for #{what}"
  end

  def open_viewer(selected)
    hash = "##{Base64.strict_encode64(JSON.generate(selectModels: selected))}"
    @browser.go_to("file://#{output_path}#{hash}")
    wait_until("the diagram to draw") { @browser.evaluate("!!document.querySelector('#preview svg')") }
  end

  def click_button(label)
    @browser.evaluate("[...document.querySelectorAll('button')].find((button) => button.textContent.trim() === #{label.to_json}).click()")
  end

  def downloaded(name)
    path = File.join(download_dir, name)
    wait_until("#{name} to be downloaded") { File.exist?(path) && File.size(path) > 0 && Dir[File.join(download_dir, "*.crdownload")].empty? }
    path
  end

  def drawn_size
    @browser.evaluate("(() => { const svg = document.querySelector('#preview svg'); return [svg.width.baseVal.value, svg.height.baseVal.value] })()")
  end

  def png_size(path)
    bytes = File.binread(path)
    expect(bytes.byteslice(0, 8).bytes).to eq([137, 80, 78, 71, 13, 10, 26, 10])
    bytes.byteslice(16, 8).unpack("NN")
  end

  def corner_colors(path, mime)
    source = "data:#{mime};base64,#{Base64.strict_encode64(File.binread(path))}"
    @browser.evaluate(<<~JS.strip, source)
      (async (source) => {
        const image = new Image()
        image.src = source
        await image.decode()
        const canvas = document.createElement("canvas")
        canvas.width = image.naturalWidth
        canvas.height = image.naturalHeight
        const context = canvas.getContext("2d")
        context.drawImage(image, 0, 0)
        const [right, bottom] = [canvas.width - 3, canvas.height - 3]
        const corners = [[2, 2], [right, 2], [2, bottom], [right, bottom]]
        return corners.map(([x, y]) => [...context.getImageData(x, y, 1, 1).data])
      })(arguments[0])
    JS
  end

  let(:viewer_background) { [17, 24, 39, 255] }

  context "when a small diagram is downloaded as PNG" do
    it "saves a PNG as large as the drawn diagram" do
      open_viewer(%w[User Post])
      width, height = drawn_size

      click_button("Download PNG File")

      expect(png_size(downloaded("mermaid_erd.png"))).to eq([width.floor, height.floor])
    end

    it "paints the background the viewer shows, so the light relation lines stay visible on any page" do
      open_viewer(%w[User Post])

      click_button("Download PNG File")

      expect(corner_colors(downloaded("mermaid_erd.png"), "image/png")).to all(eq(viewer_background))
    end
  end

  context "when a small diagram is downloaded as SVG" do
    it "saves the drawn diagram as a complete SVG document" do
      open_viewer(%w[User Post])

      click_button("Download SVG File")

      svg = File.read(downloaded("mermaid_erd.svg"))
      expect(svg).to start_with("<svg")
      expect(svg).to end_with("</svg>")
      expect(svg).to include("User", "Post")
    end

    it "paints the background the viewer shows, so the light relation lines stay visible on any page" do
      open_viewer(%w[User Post])

      click_button("Download SVG File")

      expect(corner_colors(downloaded("mermaid_erd.svg"), "image/svg+xml")).to all(eq(viewer_background))
    end
  end

  context "when the diagram is too large for any browser to draw on one canvas" do
    let(:schema) do
      {
        Models: %w[Alpha Beta Gamma Delta Epsilon Zeta].map { |name| model(name, column_count: 450, column_name_length: 450) },
        Relations: []
      }
    end

    it "saves a PNG scaled down to fit, keeping the proportions, instead of an empty file" do
      open_viewer(%w[Alpha Beta Gamma Delta Epsilon Zeta])
      width, height = drawn_size

      click_button("Download PNG File")

      saved_width, saved_height = png_size(downloaded("mermaid_erd.png"))
      expect(saved_width).to be < width
      expect(saved_width.to_f / saved_height).to be_within(0.01).of(width / height)
      expect(@browser.evaluate("!!document.querySelector('[role=alert]')")).to be(false)
    end
  end
end
