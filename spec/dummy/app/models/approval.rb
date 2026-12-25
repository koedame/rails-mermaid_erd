class Approval < Review
  belongs_to :reviewer, class_name: "Author", foreign_key: "approver_id", required: true
  belongs_to :requester, class_name: "Author"
end
