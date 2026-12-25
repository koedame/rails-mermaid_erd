class CreateAssociationShapeFixtures < ActiveRecord::Migration[5.2]
  def change
    # A namespaced model: `Library.table_name_prefix` puts its tables under
    # `library_`.
    create_table :library_shelves do |t|
      t.string :name, null: false
    end

    create_table :library_books do |t|
      t.bigint :shelf_id, null: false
      t.bigint :curator_id
      t.string :title, null: false
    end

    # A model that points at its own table.
    create_table :categories do |t|
      t.bigint :parent_id
      t.string :name, null: false
    end

    # A table with no primary key at all.
    create_table :page_views, id: false do |t|
      t.bigint :post_id
      t.string :path, null: false
      t.datetime :viewed_at, null: false
    end

    # A join table with a name Rails would not pick and no model of its own.
    create_table :courses do |t|
      t.string :title, null: false
    end

    create_table :students do |t|
      t.string :name, null: false
    end

    create_table :enrollments, id: false do |t|
      t.bigint :course_id, null: false
      t.bigint :student_id, null: false
    end
  end
end
