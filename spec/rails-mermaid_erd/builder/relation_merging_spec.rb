require "spec_helper"

# Associations that describe the same link between two tables are drawn as one
# line, and associations that describe different links are drawn as separate
# lines. Which models happen to sort first must not change either outcome.
describe RailsMermaidErd::Builder do
  describe ".model_data merging associations into relation lines" do
    let(:result) { described_class.model_data }
    let(:author_post_lines) do
      result[:Relations].select { |r| [r[:LeftModelName], r[:RightModelName]].sort == ["Author", "Post"] && r[:Line] == "--" }
    end
    let(:author_comment_lines) do
      result[:Relations].select { |r| [r[:LeftModelName], r[:RightModelName]].sort == ["Author", "Comment"] && r[:Line] == "--" }
    end

    context "when a model belongs to the same model twice and only one link is optional" do
      it "keeps the required link drawn as required" do
        expect(author_post_lines).to include(
          hash_including(LeftModelName: "Author", LeftValue: "||", RightModelName: "Post", RightValue: "o{", Comment: "HM:posts, BT:author")
        )
      end

      it "draws the optional link as its own optional line" do
        expect(author_post_lines).to include(
          hash_including(LeftModelName: "Author", LeftValue: "|o", RightModelName: "Post", RightValue: "o{", Comment: "BT:editor")
        )
      end
    end

    context "when a model that sorts before its target has many of it twice through the same foreign key" do
      it "draws a single line naming both associations" do
        expect(author_comment_lines).to contain_exactly(
          hash_including(LeftModelName: "Author", RightModelName: "Comment", Comment: "HM:comments, HM:recent_comments, BT:author")
        )
      end
    end

    context "when a model that sorts after its target has many of it twice through the same foreign key" do
      it "draws a single line naming both associations" do
        lines = result[:Relations].select { |r| [r[:LeftModelName], r[:RightModelName]].sort == ["Comment", "Post"] }
        expect(lines).to contain_exactly(
          hash_including(LeftModelName: "Post", RightModelName: "Comment", Comment: "BT:post, HM:comments, HM:complaints")
        )
      end
    end

    context "when a has_many names an inverse association that does not exist" do
      it "still draws it on the line of the belongs_to that holds the same column" do
        lines = result[:Relations].select { |r| [r[:LeftModelName], r[:RightModelName]].sort == ["PostsTag", "Tag"] }
        expect(lines).to contain_exactly(
          {LeftModelName: "Tag", LeftValue: "||", Line: "--", RightModelName: "PostsTag", RightValue: "o{", Comment: "BT:tag, HM:posts_tags"}
        )
      end
    end

    context "when a has_many through names a source association whose class_name differs from its name" do
      it "draws the line to the class the source association points at, not to a model named after the source" do
        through_lines = result[:Relations].select { |r| r[:Comment].include?("HMT:readers") }
        expect(through_lines).to contain_exactly(hash_including(LeftModelName: "Author", RightModelName: "Post"))
      end

      it "draws no line to a model that does not exist" do
        model_names = result[:Models].map { |model| model[:ModelName] }
        endpoints = result[:Relations].flat_map { |r| [r[:LeftModelName], r[:RightModelName]] }
        expect(endpoints - model_names).to be_empty
      end
    end

    context "when a model has one of another model through a third" do
      it "draws the end it reaches as at most one" do
        expect(result[:Relations]).to include(
          {LeftModelName: "AuthorProfile", LeftValue: "|o", Line: "..", RightModelName: "UserImage", RightValue: "o{", Comment: "HOT:profile"}
        )
      end
    end
  end
end
