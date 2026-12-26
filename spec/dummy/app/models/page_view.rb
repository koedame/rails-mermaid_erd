# The table has no primary key, so no column is a `PK`.
class PageView < ApplicationRecord
  belongs_to :post, optional: true
end
