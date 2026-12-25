class Rejection < Review
  belongs_to :reviewer, class_name: "Author", foreign_key: "rejecter_id", optional: true
  belongs_to :requester, class_name: "Author", optional: true
end
