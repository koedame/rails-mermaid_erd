require "spec_helper"

# The diagram must name the same entities, with the same keys and lines, on
# every Rails the gem supports. Each context below is one shape of model or
# association; the dummy app's models and `model_data_spec.rb` pin the rest.
describe RailsMermaidErd::Builder do
  describe ".model_data association shapes" do
    let(:result) { described_class.model_data }
    let(:model_names) { result[:Models].map { |m| m[:ModelName] } }
    let(:endpoints) { result[:Relations].flat_map { |r| [r[:LeftModelName], r[:RightModelName]] } }

    def relations_between(left, right)
      result[:Relations].select { |r| [r[:LeftModelName], r[:RightModelName]].sort == [left, right].sort }
    end

    def keys_of(model_name)
      result[:Models].find { |m| m[:ModelName] == model_name }[:Columns].to_h { |column| [column[:name], column[:key]] }
    end

    context "when models live in a namespace" do
      it "names them with the namespace" do
        expect(model_names).to include("Library::Shelf", "Library::Book")
      end

      it "draws a has_many that does not name the namespace to the namespaced model" do
        expect(relations_between("Library::Book", "Library::Shelf")).to contain_exactly(
          hash_including(LeftModelName: "Library::Shelf", RightModelName: "Library::Book", Comment: "BT:shelf, HM:books")
        )
      end

      it "draws a belongs_to that names a model outside the namespace with a leading `::` to that model" do
        expect(relations_between("Author", "Library::Book")).to contain_exactly(
          hash_including(LeftModelName: "Author", LeftValue: "|o", RightModelName: "Library::Book", Comment: "BT:curator")
        )
      end

      it "never names a relation endpoint that has no entity" do
        expect(endpoints - model_names).to be_empty
      end
    end

    context "when an association goes through something that leads to no model" do
      let(:labels) { result[:Relations].flat_map { |r| r[:Comment].split(", ") } }

      it "builds the diagram without a line for a `through:` naming no association" do
        expect(labels).not_to include("HMT:strays")
      end

      it "builds the diagram without a line for a `through:` naming a polymorphic `belongs_to`" do
        expect(labels).not_to include("HMT:sibling_care_types")
      end
    end

    context "when a model points at its own table" do
      it "draws one line from the model to itself, naming both associations" do
        expect(relations_between("Category", "Category")).to contain_exactly(
          {LeftModelName: "Category", LeftValue: "|o", Line: "--", RightModelName: "Category", RightValue: "o{", Comment: "HM:children, BT:parent"}
        )
      end
    end

    context "when sibling subclasses name an association alike" do
      let(:lines) { relations_between("Author", "Review") }

      it "draws a line for each column the association is kept in" do
        expect(lines.map { |r| r[:Comment] }).to contain_exactly("BT:reviewer", "BT:reviewer", "BT:requester")
      end

      it "draws a line as optional when any of its declarations is optional, whichever model loads first" do
        expect(lines.map { |r| [r[:Comment], r[:LeftValue]] }).to contain_exactly(["BT:reviewer", "||"], ["BT:reviewer", "|o"], ["BT:requester", "|o"])
      end

      it "marks each of those columns as a foreign key" do
        expect(keys_of("Review")).to include("approver_id" => "FK", "rejecter_id" => "FK", "requester_id" => "FK", "type" => "")
      end
    end

    context "when ActiveRecord does not require `belongs_to` by default" do
      around do |example|
        required_by_default = ActiveRecord::Base.belongs_to_required_by_default
        ActiveRecord::Base.belongs_to_required_by_default = false
        example.run
      ensure
        ActiveRecord::Base.belongs_to_required_by_default = required_by_default
      end

      it "draws a `belongs_to` without options as optional" do
        expect(relations_between("Author", "AuditLog").map { |r| r[:LeftValue] }).to eq(["|o"])
      end

      it "still draws a `required: true` one as required" do
        expect(relations_between("Author", "Review").map { |r| r[:LeftValue] }).to include("||")
      end
    end

    context "when a table has no primary key" do
      it "marks no column as a primary key" do
        expect(keys_of("PageView").values).not_to include("PK")
      end

      it "still marks the column a belongs_to names as a foreign key" do
        expect(keys_of("PageView")).to include("post_id" => "FK", "path" => "")
      end
    end

    context "when a has_and_belongs_to_many joins through a table with its own name and no model" do
      it "draws one HABTM line and no entity for the join table" do
        expect(relations_between("Course", "Student")).to contain_exactly(
          {LeftModelName: "Course", LeftValue: "}o", Line: "..", RightModelName: "Student", RightValue: "o{", Comment: "HABTM"}
        )
        expect(result[:Models].map { |m| m[:TableName] }).not_to include("enrollments")
      end
    end
  end
end
