require "spec_helper"

describe RailsMermaidErd::Builder.model_data do
  let(:result) { RailsMermaidErd::Builder.model_data }

  # Before Rails 7.1 a composite primary key reads as no primary key at all.
  let(:composite_primary_key_key) { (ActiveRecord.version >= Gem::Version.new("7.1")) ? "PK" : "" }

  it "Model includes" do
    expect(result[:Models]).to match_array([{
      TableName: "attendances",
      TableComment: "",
      ModelName: "Attendance",
      IsModelExist: true,
      Columns: [
        {name: "id", type: :integer, key: "PK", comment: nil},
        {name: "member_code", type: :string, key: "", comment: nil},
        {name: "organization_code", type: :string, key: "", comment: nil}
      ]
    }, {
      TableName: "reviews",
      TableComment: "",
      ModelName: "Review",
      IsModelExist: true,
      Columns: [
        {name: "id", type: :integer, key: "PK", comment: nil},
        {name: "approver_id", type: :integer, key: "FK", comment: nil},
        {name: "rejecter_id", type: :integer, key: "FK", comment: nil},
        {name: "requester_id", type: :integer, key: "FK", comment: nil},
        {name: "type", type: :string, key: "", comment: nil}
      ]
    }, {
      TableName: "audit_logs",
      TableComment: "",
      ModelName: "AuditLog",
      IsModelExist: true,
      Columns: [
        {name: "id", type: :integer, key: "PK", comment: nil},
        {name: "action", type: :string, key: "", comment: nil},
        {name: "created_at", type: :datetime, key: "", comment: nil},
        {name: "updated_at", type: :datetime, key: "", comment: nil},
        {name: "user_id", type: :integer, key: "FK", comment: nil}
      ]
    }, {
      TableName: "user_images",
      TableComment: "uploaded image by user",
      ModelName: "UserImage",
      IsModelExist: true,
      Columns: [
        {name: "id", type: :integer, key: "PK", comment: nil},
        {name: "created_at", type: :datetime, key: "", comment: nil},
        {name: "image", type: :string, key: "", comment: "Avatar image"},
        {name: "updated_at", type: :datetime, key: "", comment: nil},
        {name: "user_id", type: :integer, key: "FK", comment: nil}
      ]
    }, {
      TableName: "tags",
      TableComment: "",
      ModelName: "Tag",
      IsModelExist: true,
      Columns: [
        {name: "id", type: :integer, key: "PK", comment: nil},
        {name: "created_at", type: :datetime, key: "", comment: nil},
        {name: "name", type: :string, key: "", comment: "always lowercase"},
        {name: "updated_at", type: :datetime, key: "", comment: nil}
      ]
    }, {
      TableName: "posts_tags",
      TableComment: "",
      ModelName: "PostsTag",
      IsModelExist: true,
      Columns: [
        {name: "id", type: :integer, key: "PK", comment: nil},
        {name: "created_at", type: :datetime, key: "", comment: nil},
        {name: "post_id", type: :integer, key: "FK", comment: nil},
        {name: "tag_id", type: :integer, key: "FK", comment: nil},
        {name: "updated_at", type: :datetime, key: "", comment: nil}
      ]
    }, {
      TableName: "posts",
      TableComment: "",
      ModelName: "Post",
      IsModelExist: true,
      Columns: [
        {name: "id", type: :integer, key: "PK", comment: nil},
        {name: "created_at", type: :datetime, key: "", comment: nil},
        {name: "editor_id", type: :integer, key: "FK", comment: nil},
        {name: "title", type: :string, key: "", comment: "post title"},
        {name: "updated_at", type: :datetime, key: "", comment: nil},
        {name: "user_id", type: :integer, key: "FK", comment: nil}
      ]
    }, {
      TableName: "comments",
      TableComment: "",
      ModelName: "Comment",
      IsModelExist: true,
      Columns: [
        {name: "id", type: :integer, key: "PK", comment: nil},
        {name: "body", type: :string, key: "", comment: nil},
        {name: "created_at", type: :datetime, key: "", comment: nil},
        {name: "flagged_comment_id", type: :integer, key: "FK", comment: nil},
        {name: "post_id", type: :integer, key: "FK", comment: nil},
        {name: "type", type: :string, key: "", comment: nil},
        {name: "updated_at", type: :datetime, key: "", comment: nil},
        {name: "user_id", type: :integer, key: "FK", comment: nil}
      ]
    }, {
      TableName: "user_profiles",
      TableComment: "",
      ModelName: "AuthorProfile",
      IsModelExist: true,
      Columns: [
        {name: "id", type: :integer, key: "PK", comment: nil},
        {name: "birthday", type: :date, key: "", comment: "Birthday"},
        {name: "created_at", type: :datetime, key: "", comment: nil},
        {name: "updated_at", type: :datetime, key: "", comment: nil},
        {name: "user_id", type: :integer, key: "FK", comment: nil}
      ]
    }, {
      TableName: "users",
      TableComment: "",
      ModelName: "Author",
      IsModelExist: true,
      Columns: [
        {name: "id", type: :integer, key: "PK", comment: nil},
        {name: "created_at", type: :datetime, key: "", comment: nil},
        {name: "email", type: :string, key: "", comment: "login email"},
        {name: "name", type: :string, key: "", comment: "nickname"},
        {name: "updated_at", type: :datetime, key: "", comment: nil}
      ]
    }, {
      TableName: "care_types",
      TableComment: "",
      ModelName: "CareType",
      IsModelExist: true,
      Columns: [
        {name: "id", type: :integer, key: "PK", comment: nil},
        {name: "created_at", type: :datetime, key: "", comment: nil},
        {name: "name", type: :string, key: "", comment: nil},
        {name: "updated_at", type: :datetime, key: "", comment: nil}
      ]
    }, {
      TableName: "caregiver_matching_infos",
      TableComment: "",
      ModelName: "CaregiverMatchingInfo",
      IsModelExist: true,
      Columns: [
        {name: "id", type: :integer, key: "PK", comment: nil},
        {name: "created_at", type: :datetime, key: "", comment: nil},
        {name: "first_name", type: :string, key: "", comment: nil},
        {name: "updated_at", type: :datetime, key: "", comment: nil}
      ]
    }, {
      TableName: "coordinator_matching_infos",
      TableComment: "",
      ModelName: "CoordinatorMatchingInfo",
      IsModelExist: true,
      Columns: [
        {name: "id", type: :integer, key: "PK", comment: nil},
        {name: "created_at", type: :datetime, key: "", comment: nil},
        {name: "first_name", type: :string, key: "", comment: nil},
        {name: "updated_at", type: :datetime, key: "", comment: nil}
      ]
    }, {
      TableName: "matching_info_care_types",
      TableComment: "",
      ModelName: "MatchingInfoCareType",
      IsModelExist: true,
      Columns: [
        {name: "id", type: :integer, key: "PK", comment: nil},
        {name: "care_type_id", type: :integer, key: "FK", comment: nil},
        {name: "created_at", type: :datetime, key: "", comment: nil},
        {name: "matching_info_id", type: :integer, key: "FK", comment: nil},
        {name: "matching_info_type", type: :string, key: "", comment: nil},
        {name: "updated_at", type: :datetime, key: "", comment: nil}
      ]
    }, {
      TableName: "bookmarks",
      TableComment: "",
      ModelName: "Bookmark",
      IsModelExist: true,
      Columns: [
        {name: "id", type: :integer, key: "PK", comment: nil},
        {name: "created_at", type: :datetime, key: "", comment: nil},
        {name: "post_id", type: :integer, key: "FK", comment: nil},
        {name: "reader_id", type: :integer, key: "FK", comment: nil},
        {name: "updated_at", type: :datetime, key: "", comment: nil}
      ]
    }, {
      TableName: "notes",
      TableComment: "",
      ModelName: "Note",
      IsModelExist: true,
      Columns: [
        {name: "id", type: :integer, key: "PK", comment: nil},
        {name: "body", type: :string, key: "", comment: nil},
        {name: "created_at", type: :datetime, key: "", comment: nil},
        {name: "post_id", type: :integer, key: "FK", comment: nil},
        {name: "updated_at", type: :datetime, key: "", comment: nil}
      ]
    }, {
      TableName: "memberships",
      TableComment: "",
      ModelName: "Membership",
      IsModelExist: true,
      Columns: [
        {name: "member_code", type: :string, key: composite_primary_key_key, comment: nil},
        {name: "organization_code", type: :string, key: composite_primary_key_key, comment: nil},
        {name: "role", type: :string, key: "", comment: nil}
      ]
    }, {
      TableName: "library_shelves",
      TableComment: "",
      ModelName: "Library::Shelf",
      IsModelExist: true,
      Columns: [
        {name: "id", type: :integer, key: "PK", comment: nil},
        {name: "name", type: :string, key: "", comment: nil}
      ]
    }, {
      TableName: "library_books",
      TableComment: "",
      ModelName: "Library::Book",
      IsModelExist: true,
      Columns: [
        {name: "id", type: :integer, key: "PK", comment: nil},
        {name: "curator_id", type: :integer, key: "FK", comment: nil},
        {name: "shelf_id", type: :integer, key: "FK", comment: nil},
        {name: "title", type: :string, key: "", comment: nil}
      ]
    }, {
      TableName: "categories",
      TableComment: "",
      ModelName: "Category",
      IsModelExist: true,
      Columns: [
        {name: "id", type: :integer, key: "PK", comment: nil},
        {name: "name", type: :string, key: "", comment: nil},
        {name: "parent_id", type: :integer, key: "FK", comment: nil}
      ]
    }, {
      TableName: "page_views",
      TableComment: "",
      ModelName: "PageView",
      IsModelExist: true,
      Columns: [
        {name: "path", type: :string, key: "", comment: nil},
        {name: "post_id", type: :integer, key: "FK", comment: nil},
        {name: "viewed_at", type: :datetime, key: "", comment: nil}
      ]
    }, {
      TableName: "courses",
      TableComment: "",
      ModelName: "Course",
      IsModelExist: true,
      Columns: [
        {name: "id", type: :integer, key: "PK", comment: nil},
        {name: "title", type: :string, key: "", comment: nil}
      ]
    }, {
      TableName: "students",
      TableComment: "",
      ModelName: "Student",
      IsModelExist: true,
      Columns: [
        {name: "id", type: :integer, key: "PK", comment: nil},
        {name: "name", type: :string, key: "", comment: nil}
      ]
    }])
  end

  it "Relation includes" do
    expect(result[:Relations]).to match_array([{
      LeftModelName: "Author",
      LeftValue: "||",
      Line: "--",
      RightModelName: "Review",
      RightValue: "o{",
      Comment: "BT:reviewer"
    }, {
      LeftModelName: "Author",
      LeftValue: "|o",
      Line: "--",
      RightModelName: "Review",
      RightValue: "o{",
      Comment: "BT:reviewer"
    }, {
      LeftModelName: "Author",
      LeftValue: "|o",
      Line: "--",
      RightModelName: "Review",
      RightValue: "o{",
      Comment: "BT:requester"
    }, {
      LeftModelName: "Author",
      LeftValue: "||",
      Line: "--",
      RightModelName: "AuditLog",
      RightValue: "o{",
      Comment: "BT:user, HM:audit_logs"
    }, {
      LeftModelName: "Author",
      LeftValue: "||",
      Line: "--",
      RightModelName: "Post",
      RightValue: "o{",
      Comment: "HM:posts, BT:author"
    }, {
      LeftModelName: "Author",
      LeftValue: "|o",
      Line: "--",
      RightModelName: "Post",
      RightValue: "o{",
      Comment: "BT:editor"
    }, {
      LeftModelName: "Author",
      LeftValue: "||",
      Line: "--",
      RightModelName: "Comment",
      RightValue: "o{",
      Comment: "HM:comments, HM:recent_comments, BT:author"
    }, {
      LeftModelName: "Author",
      LeftValue: "}o",
      Line: "..",
      RightModelName: "Post",
      RightValue: "o{",
      Comment: "HMT:comment_posts, HMT:comment_authors, HMT:readers"
    }, {
      LeftModelName: "Author",
      LeftValue: "|o",
      Line: "--",
      RightModelName: "UserImage",
      RightValue: "o{",
      Comment: "HM:images, BT:user"
    }, {
      LeftModelName: "AuthorProfile",
      LeftValue: "|o",
      Line: "..",
      RightModelName: "UserImage",
      RightValue: "o{",
      Comment: "HOT:profile"
    }, {
      LeftModelName: "Author",
      LeftValue: "||",
      Line: "--",
      RightModelName: "AuthorProfile",
      RightValue: "o|",
      Comment: "HO:profile, BT:author"
    }, {
      LeftModelName: "Post",
      LeftValue: "||",
      Line: "--",
      RightModelName: "Comment",
      RightValue: "o{",
      Comment: "BT:post, HM:comments, HM:complaints"
    }, {
      LeftModelName: "Comment",
      LeftValue: "||",
      Line: "--",
      RightModelName: "Comment",
      RightValue: "o{",
      Comment: "BT:flagged_comment"
    }, {
      LeftModelName: "Post",
      LeftValue: "||",
      Line: "--",
      RightModelName: "Bookmark",
      RightValue: "o{",
      Comment: "BT:post, HM:bookmarks"
    }, {
      LeftModelName: "Author",
      LeftValue: "||",
      Line: "--",
      RightModelName: "Bookmark",
      RightValue: "o{",
      Comment: "BT:reader"
    }, {
      LeftModelName: "Post",
      LeftValue: "||",
      Line: "--",
      RightModelName: "Note",
      RightValue: "o{",
      Comment: "HM:notes"
    }, {
      LeftModelName: "Post",
      LeftValue: "}o",
      Line: "..",
      RightModelName: "Tag",
      RightValue: "o{",
      Comment: "HABTM"
    }, {
      LeftModelName: "Post",
      LeftValue: "||",
      Line: "--",
      RightModelName: "PostsTag",
      RightValue: "o{",
      Comment: "BT:post"
    }, {
      LeftModelName: "Tag",
      LeftValue: "||",
      Line: "--",
      RightModelName: "PostsTag",
      RightValue: "o{",
      Comment: "BT:tag, HM:posts_tags"
    }, {
      LeftModelName: "CareType",
      LeftValue: "||",
      Line: "--",
      RightModelName: "MatchingInfoCareType",
      RightValue: "o{",
      Comment: "HM:matching_info_care_types, BT:care_type"
    }, {
      LeftModelName: "CareType",
      LeftValue: "}o",
      Line: "..",
      RightModelName: "CoordinatorMatchingInfo",
      RightValue: "o{",
      Comment: "HMT:coordinator_matching_infos, HMT:care_types"
    }, {
      LeftModelName: "CareType",
      LeftValue: "}o",
      Line: "..",
      RightModelName: "CaregiverMatchingInfo",
      RightValue: "o{",
      Comment: "HMT:caregiver_matchings, HMT:care_types"
    }, {
      LeftModelName: "CaregiverMatchingInfo",
      LeftValue: "||",
      Line: "--",
      RightModelName: "MatchingInfoCareType",
      RightValue: "o{",
      Comment: "HM:matching_info_care_types"
    }, {
      LeftModelName: "CoordinatorMatchingInfo",
      LeftValue: "||",
      Line: "--",
      RightModelName: "MatchingInfoCareType",
      RightValue: "o{",
      Comment: "HM:matching_info_care_types"
    }, {
      LeftModelName: "Library::Shelf",
      LeftValue: "||",
      Line: "--",
      RightModelName: "Library::Book",
      RightValue: "o{",
      Comment: "BT:shelf, HM:books"
    }, {
      LeftModelName: "Author",
      LeftValue: "|o",
      Line: "--",
      RightModelName: "Library::Book",
      RightValue: "o{",
      Comment: "BT:curator"
    }, {
      LeftModelName: "Category",
      LeftValue: "|o",
      Line: "--",
      RightModelName: "Category",
      RightValue: "o{",
      Comment: "HM:children, BT:parent"
    }, {
      LeftModelName: "Post",
      LeftValue: "|o",
      Line: "--",
      RightModelName: "PageView",
      RightValue: "o{",
      Comment: "BT:post"
    }, {
      LeftModelName: "Course",
      LeftValue: "}o",
      Line: "..",
      RightModelName: "Student",
      RightValue: "o{",
      Comment: "HABTM"
    }])
  end
end
