class Library::Book < ApplicationRecord
  belongs_to :shelf
  # A namespaced model pointing at a model outside its namespace.
  belongs_to :curator, class_name: "::Author", optional: true
end
