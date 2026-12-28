require "spec_helper"
require "rake"
require "ferrum"
require "json"
require "base64"
require "stringio"

describe "diagram source for database names, types and comments, as the bundled Mermaid reads it" do
  let(:output_path) { Rails.root.join("tmp/mermaid_erd_parse_spec.html") }

  before(:all) do
    Rake::Task.define_task(:environment) unless Rake::Task.task_defined?(:environment)
    Rails.application.load_tasks unless Rake::Task.task_defined?("mermaid_erd")
    @browser = HeadlessBrowser.launch(browser_options: {"no-sandbox" => nil, "lang" => "en-US"})
  end

  after(:all) { @browser&.quit }

  def column(name, type: :string, comment: nil)
    {name: name, type: type, key: "", comment: comment}
  end

  def model(name, comment: "", columns: [column("id", type: :integer)])
    {TableName: name.underscore.tr("/", "_"), TableComment: comment, ModelName: name, IsModelExist: true, Columns: columns}
  end

  def relation(left, right)
    {LeftModelName: left, LeftValue: "||", Line: "--", RightValue: "o{", RightModelName: right, Comment: "HM:items"}
  end

  def schema(*models, relations: [])
    {Models: models, Relations: relations}
  end

  def wait_until(what)
    100.times do
      return if yield
      sleep 0.05
    end
    raise "timed out waiting for #{what}"
  end

  def settled(promise, source)
    @browser.execute("window.settled = undefined; #{promise}.then((value) => { window.settled = value })", source)
    wait_until("Mermaid to answer") { @browser.evaluate("window.settled !== undefined") }
    @browser.evaluate("window.settled")
  end

  def parse_error(source)
    @browser.go_to("about:blank")
    @browser.add_script_tag(path: File.expand_path("../../lib/templates/vendor/mermaid.min.js", __dir__))
    settled("mermaid.parse(arguments[0]).then(() => '', (error) => String(error.message || error))", source)
  end

  def relationship_count(source)
    parse_error(source)
    settled("mermaid.mermaidAPI.getDiagramFromText(arguments[0]).then((diagram) => diagram.db.getRelationships().length)", source)
  end

  def printed(result)
    RailsMermaidErd::MermaidText.build(result)
  end

  %w[Style Class End One Many To Subgraph Style::Guide End::User One::Thing].each do |name|
    context "when a model is named #{name}" do
      it "is accepted by Mermaid, relation included" do
        result = schema(model(name), model("Item"), relations: [relation(name, "Item")])

        expect(parse_error(printed(result))).to eq("")
        expect(relationship_count(printed(result))).to eq(1)
      end
    end
  end

  ["2fa_secret", "1st_name", "pk", "fk", "UK", "pk-id", "-flag", "first name", "price$", "a/b", "why?", "a:b", "a#b", "ratio%", "a`b", %(say "hi")].each do |name|
    context "when a column is named #{name.inspect}" do
      it "is accepted by Mermaid" do
        result = schema(model("Item", columns: [column(name)]))

        expect(parse_error(printed(result))).to eq("")
      end
    end
  end

  context "when a column name has to be rewritten" do
    it "keeps the original name in the column comment, ahead of the comment the column already has" do
      result = schema(model("Item", columns: [column("2fa_secret"), column("first name", comment: "given name"), column("pk_id"), column("名前")]))

      output = printed(result)

      expect(output).to include(%(        string _2fa_secret  "name: 2fa_secret"\n))
      expect(output).to include(%(        string first_name  "name: first name / given name"\n))
      expect(output).to include(%(        string pk_id  ""\n))
      expect(output).to include(%(        string 名前  ""\n))
    end
  end

  ["character varying", "geometry(Point, 4326)", %("MyType"), "uk.price", "enum('a','b')", nil, ""].each do |type|
    context "when a column type is #{type.inspect}" do
      it "is accepted by Mermaid" do
        result = schema(model("Item", columns: [column("value", type: type)]))

        expect(parse_error(printed(result))).to eq("")
      end
    end
  end

  context "when a column has a type ActiveRecord does not know" do
    before do
      ActiveRecord::Base.connection.add_column(:tags, :search_terms, "tsquery")
      Tag.reset_column_information
    end

    after { Tag.reset_column_information }

    def model_data_without_type_warnings
      stderr = $stderr
      $stderr = StringIO.new
      RailsMermaidErd::Builder.model_data
    ensure
      $stderr = stderr
    end

    it "names the database type, and Mermaid accepts the diagram" do
      output = printed(model_data_without_type_warnings)

      expect(output).to include(%(        tsquery search_terms  ""\n))
      expect(parse_error(output)).to eq("")
    end
  end

  ["tax rate 10% items", 'a\b', "税率 10% の商品", "text direction LR", "sort Direction  tbd"].each do |comment|
    context "when a table comment is #{comment.inspect}" do
      it "is accepted by Mermaid, relation included" do
        result = schema(model("Item", comment: comment), model("Order"), relations: [relation("Item", "Order")])

        expect(parse_error(printed(result))).to eq("")
        expect(relationship_count(printed(result))).to eq(1)
      end
    end
  end

  context "when a column comment holds two tildes" do
    it "is accepted by Mermaid" do
      result = schema(model("Item", columns: [column("size", comment: "1~10, 20~30")]))

      expect(parse_error(printed(result))).to eq("")
    end
  end

  context "when the viewer draws all of them with every detail turned on" do
    let(:result) do
      schema(
        model("Class", comment: "text direction LR"),
        model("End", comment: 'C:\tmp', columns: [column("pk", type: "character varying")]),
        model("Style::Guide", comment: "税率 10% の商品", columns: [column("2fa_secret"), column("value", type: nil), column("size", comment: "1~10, 20~30")]),
        relations: [relation("Style::Guide", "End"), relation("End", "Class")]
      )
    end

    before do
      FileUtils.mkdir_p(File.dirname(output_path))
      allow(RailsMermaidErd::Builder).to receive(:model_data).and_return(result)
      allow(RailsMermaidErd.configuration).to receive(:result_path).and_return(output_path.relative_path_from(Rails.root).to_s)
      Rake::Task["mermaid_erd"].reenable
      Rake::Task["mermaid_erd"].invoke
      HeadlessBrowser.allow_clipboard(@browser)
      state = {selectModels: result[:Models].map { |m| m[:ModelName] }, isShowKey: true, isShowComment: true, isShowTableComment: true, isShowRelationComment: true}
      @browser.go_to("about:blank")
      @browser.go_to("file://#{output_path}##{Base64.strict_encode64(JSON.generate(state))}")
      wait_until("the viewer to draw or fail") { @browser.evaluate("!!document.querySelector('#preview svg, [role=alert]')") }
    end

    after { FileUtils.rm_f(output_path) }

    def copied_code
      @browser.css("button").find { |button| button.text.strip == "Copy Mermaid Code" }.click
      wait_until("the Mermaid code to be copied") do
        @browser.execute("navigator.clipboard.readText().then((text) => { window.copiedText = text })")
        @browser.evaluate("window.copiedText || ''").start_with?("erDiagram")
      end
      @browser.evaluate("window.copiedText")
    end

    it "draws the diagram with the comments reading as they do in the database" do
      expect(@browser.evaluate("!!document.querySelector('[role=alert]')")).to be(false)
      drawn = @browser.evaluate("[...document.querySelectorAll('#preview svg text')].map((node) => node.textContent).join('\\n')")
      expect(drawn).to include("Style--Guide / 税率 10% の商品", 'End / C:\tmp', "Class / text direction LR", "1~10, 20~30", "_2fa_secret")
    end

    it "copies the same source as mermaid_erd:print writes" do
      without_restore_hash = copied_code.lines.reject { |line| line.start_with?("    %% Restore Hash:") }.join

      expect(without_restore_hash.chomp).to eq(printed(result).chomp)
    end
  end
end
