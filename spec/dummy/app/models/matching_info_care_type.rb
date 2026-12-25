class MatchingInfoCareType < ApplicationRecord
  belongs_to :care_type
  belongs_to :matching_info, polymorphic: true
  has_many :sibling_care_types, through: :matching_info
end
