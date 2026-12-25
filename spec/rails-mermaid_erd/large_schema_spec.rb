require "spec_helper"
require "open3"
require "tmpdir"
require "json"
require "base64"
require_relative "../support/large_schema"

describe "an application with hundreds of models" do
  before(:all) do
    @plan = LargeSchema.plan
    @app_dir = Dir.mktmpdir("large_schema_app")
    @database = "large_schema_#{Process.pid}"
    LargeSchema.write_app(@app_dir, @plan, database: @database)
    @html = generate_viewer(@app_dir)
    @schema = JSON.parse(@html[%r{window\.SCHEMA_DATA=(.*?)</script>}m, 1], symbolize_names: true)
    @browser = HeadlessBrowser.launch(timeout: 180, browser_options: {"no-sandbox" => nil, "lang" => "en-US"})
  end

  after(:all) do
    @browser&.quit
    run_rails(@app_dir, "db:drop")
    FileUtils.rm_rf(@app_dir)
  end

  def run_rails(dir, *tasks)
    output, status = Open3.capture2e({"RAILS_ENV" => "test"}, "ruby", "bin/rails", *tasks, chdir: dir)
    raise "bin/rails #{tasks.join(" ")} failed:\n#{output}" unless status.success?
    output
  end

  def generate_viewer(dir)
    run_rails(dir, "db:drop", "db:create", "db:schema:load")
    run_rails(dir, "mermaid_erd")
    File.read(File.join(dir, "mermaid_erd/index.html"))
  end

  let(:models) { @schema[:Models] }
  let(:relations) { @schema[:Relations] }

  it "has one entry for each of the 320 models" do
    expect(models.map { |model| model[:ModelName] }).to match_array(@plan.models.map { |model| model[:name] })
  end

  it "lists every column of every model with its type, key and comment" do
    expected = @plan.models.flat_map { |model| model[:columns].map { |c| [model[:table], c[:name], c[:type].to_s, c[:key], c[:comment].to_s] } }
    listed = models.flat_map { |model| model[:Columns].map { |c| [model[:TableName], c[:name], c[:type].to_s, c[:key], c[:comment].to_s] } }

    expect(listed).to match_array(expected)
  end

  it "has one relation for each foreign key, join table and through association, joining the models it names" do
    joined = relations.map { |relation| [relation[:LeftModelName], relation[:RightModelName]].sort }

    expect(joined).to match_array(LargeSchema.expected_relation_pairs(@plan))
    expect(joined.size).to be > 500
  end

  context "when every model is selected in the browser with the network unreachable" do
    before do
      @browser.go_to("about:blank")
      network = @browser.network
      network.respond_to?(:clear_traffic) ? network.clear_traffic : network.clear(:traffic)
      hash = Base64.strict_encode64(JSON.generate(selectModels: @plan.models.map { |model| model[:name] }))
      @browser.go_to("file://#{File.join(@app_dir, "mermaid_erd/index.html")}##{hash}")
      900.times do
        break if @browser.evaluate("!!document.querySelector('#preview svg') || !!document.querySelector('[role=alert]')")
        sleep 0.2
      end
    end

    it "draws every model and every relation without an error" do
      expect(@browser.evaluate("!!document.querySelector('[role=alert]')")).to be(false)
      expect(@browser.evaluate("document.querySelectorAll('#preview svg g.node').length")).to eq(@plan.models.size)
      expect(@browser.evaluate("document.querySelectorAll('#preview svg path.relationshipLine').length")).to eq(relations.size)
    end

    it "requests nothing except the file itself and data: URLs" do
      urls = @browser.network.traffic.map { |exchange| exchange.request.url }

      expect(urls.reject { |url| url.start_with?("file:", "data:") }).to eq([])
    end
  end
end
