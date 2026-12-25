# Nothing here names the namespace of `books`: Rails finds `Library::Book` by
# looking next to this class.
class Library::Shelf < ApplicationRecord
  has_many :books
end
