require "active_support/core_ext/string/inflections"
require "fileutils"

module LargeSchema
  PREFIXES = %w[
    Billing Catalog Shipping Support Identity Content Search Reports Backoffice Audit
    Payments Orders Inventory Marketing Events Messaging Analytics Partners Tenants Files
  ].freeze
  NOUNS = %w[
    Account Invoice Item Record Entry Profile Setting Session Token Ticket Note Rule
    Plan Batch Source Target
  ].freeze
  COLUMN_TYPES = %i[string text integer boolean datetime decimal date jsonb].freeze

  Plan = Struct.new(:models, :links)

  module_function

  def plan(model_count: 320, habtm: 40, through: 30, seed: 20_260_725)
    names = PREFIXES.product(NOUNS).map { |prefix, noun| "#{prefix}#{noun}" }
    raise ArgumentError, "at most #{names.size} models" if model_count > names.size

    random = Random.new(seed)
    models = names.first(model_count).each_with_index.map { |name, index| model_plan(name, index, random) }
    links = foreign_key_links(models, random)
    links.concat(habtm_links(models, habtm, random))
    links.concat(through_links(links, through, random))
    models.sample(5, random: random).each { |model| add_polymorphic_columns(model) }
    Plan.new(models, links)
  end

  def model_plan(name, index, random)
    columns = [{name: "id", type: :integer, key: "PK", sql: :bigint}]
    (3 + random.rand(8)).times do |n|
      type = COLUMN_TYPES[random.rand(COLUMN_TYPES.size)]
      columns << {name: "attr_#{n}_#{type}", type: type, key: "", sql: type, comment: column_comment(index, n)}
    end
    columns << {name: "created_at", type: :datetime, key: "", sql: :datetime}
    {name: name, table: table_name_for(name), columns: columns, comment: table_comment(index), parents: []}
  end

  def foreign_key_links(models, random)
    models.each_with_index.flat_map do |model, index|
      next [] if index.zero?

      (0...index).to_a.sample([index, 2].min, random: random).each_with_index.map do |parent_index, slot|
        column = "#{models[parent_index][:name].underscore}_id"
        model[:columns] << {name: column, type: :integer, key: "FK", sql: :bigint}
        link = {kind: :foreign_key, child: model[:name], parent: models[parent_index][:name], column: column,
                optional: (index % 3).zero?, constraint: ((index + slot) % 3).zero?, has_many: index.even?}
        model[:parents] << link
        link
      end
    end
  end

  def habtm_links(models, count, random)
    names = models.map { |model| model[:name] }
    pairs = names.combination(2).to_a.sample(count, random: random)
    pairs.map do |left, right|
      {kind: :habtm, left: left, right: right, table: [table_name_for(left), table_name_for(right)].sort.join("_")}
    end
  end

  def through_links(links, count, random)
    foreign_keys = links.select { |link| link[:kind] == :foreign_key }
    paths = foreign_keys.flat_map do |upper|
      foreign_keys.select { |lower| lower[:parent] == upper[:child] }.map do |lower|
        {kind: :through, owner: upper[:parent], target: lower[:child], via: upper, lower: lower}
      end
    end
    chosen = paths.uniq { |path| [path[:owner], path[:target]] }.sample(count, random: random)
    raise "only #{chosen.size} two-step paths for #{count} through associations" if chosen.size < count

    chosen
  end

  def add_polymorphic_columns(model)
    model[:columns] << {name: "subject_id", type: :integer, key: "FK", sql: :bigint}
    model[:columns] << {name: "subject_type", type: :string, key: "", sql: :string}
    model[:polymorphic] = true
  end

  def expected_relation_pairs(plan)
    plan.links.map do |link|
      case link[:kind]
      when :foreign_key then [link[:child], link[:parent]]
      when :habtm then [link[:left], link[:right]]
      when :through then [link[:owner], link[:target]]
      end.sort
    end.sort
  end

  def write_app(dest, plan, database: "large_schema_test")
    dummy = File.expand_path("../dummy", __dir__)
    gem_root = File.expand_path("../..", __dir__)
    FileUtils.mkdir_p(File.join(dest, "app/models"))
    FileUtils.mkdir_p(File.join(dest, "db"))
    FileUtils.cp_r(File.join(dummy, "config"), dest)
    FileUtils.cp(File.join(dummy, "Rakefile"), dest)
    FileUtils.cp_r(File.join(dummy, "bin"), dest)
    FileUtils.cp_r(File.join(dummy, "app/assets"), File.join(dest, "app"))
    FileUtils.cp(File.join(dummy, "app/models/application_record.rb"), File.join(dest, "app/models"))
    File.write(File.join(dest, "config/boot.rb"), boot_source(gem_root))
    database_yml = File.join(dest, "config/database.yml")
    File.write(database_yml, File.read(database_yml).sub("database: dummy_test", "database: #{database}"))
    plan.models.each do |model|
      File.write(File.join(dest, "app/models/#{model[:name].underscore}.rb"), model_source(plan, model))
    end
    File.write(File.join(dest, "db/schema.rb"), schema_source(plan))
    plan
  end

  def boot_source(gem_root)
    <<~RUBY
      ENV["BUNDLE_GEMFILE"] ||= #{File.join(gem_root, "Gemfile").inspect}

      require "bundler/setup"
      $LOAD_PATH.unshift #{File.join(gem_root, "lib").inspect}
    RUBY
  end

  def model_source(plan, model)
    lines = ["class #{model[:name]} < ApplicationRecord"]
    model[:parents].each do |link|
      optional = ", optional: true" if link[:optional]
      lines << "  belongs_to :#{link[:parent].underscore}, class_name: #{link[:parent].inspect}, foreign_key: #{link[:column].inspect}#{optional}"
    end
    lines << "  belongs_to :subject, polymorphic: true, optional: true" if model[:polymorphic]
    plan.links.each { |link| lines.concat(owned_association_lines(link, model[:name])) }
    lines << "end"
    lines.uniq.join("\n") + "\n"
  end

  def owned_association_lines(link, name)
    case link[:kind]
    when :foreign_key
      (link[:parent] == name && link[:has_many]) ? [has_many_line(link)] : []
    when :habtm
      return [] unless [link[:left], link[:right]].include?(name)

      other = (link[:left] == name) ? link[:right] : link[:left]
      ["  has_and_belongs_to_many :#{other.underscore.pluralize}_habtm, class_name: #{other.inspect}, join_table: #{link[:table].inspect}, " \
       "foreign_key: #{fk_column(name).inspect}, association_foreign_key: #{fk_column(other).inspect}"]
    when :through
      through_lines(link, name)
    end
  end

  def through_lines(link, name)
    first = link[:via]
    second = link[:lower]
    return [has_many_line(second)] if first[:child] == name
    return [] unless link[:owner] == name

    [has_many_line(first, "#{children_name(first)}_for_through"),
      "  has_many :#{children_name(second)}_through, through: :#{children_name(first)}_for_through, source: :#{children_name(second)}"]
  end

  def has_many_line(link, association = children_name(link))
    "  has_many :#{association}, class_name: #{link[:child].inspect}, foreign_key: #{link[:column].inspect}"
  end

  def schema_source(plan)
    lines = ["ActiveRecord::Schema.define(version: 2026_07_25_000000) do", '  enable_extension "plpgsql"', ""]
    plan.models.each { |model| lines.concat(create_table_lines(model)) }
    plan.links.select { |link| link[:kind] == :habtm }.each do |link|
      lines << "  create_table #{link[:table].inspect}, id: false, force: :cascade do |t|"
      lines << "    t.bigint #{fk_column(link[:left]).inspect}"
      lines << "    t.bigint #{fk_column(link[:right]).inspect}"
      lines << "  end" << ""
    end
    plan.links.select { |link| link[:kind] == :foreign_key && link[:constraint] }.each do |link|
      lines << "  add_foreign_key #{table_name_for(link[:child]).inspect}, #{table_name_for(link[:parent]).inspect}, column: #{link[:column].inspect}"
    end
    (lines << "end").join("\n") + "\n"
  end

  def create_table_lines(model)
    table_comment = ", comment: #{model[:comment].inspect}" if model[:comment]
    lines = ["  create_table #{model[:table].inspect}, force: :cascade#{table_comment} do |t|"]
    model[:columns].reject { |column| column[:name] == "id" }.each do |column|
      comment = ", comment: #{column[:comment].inspect}" if column[:comment]
      lines << "    t.#{column[:sql]} #{column[:name].inspect}#{comment}"
    end
    lines << "  end" << ""
  end

  def column_comment(index, column)
    case (index + column) % 7
    when 0 then "Column #{column} of model #{index}"
    when 1 then "He said \"hello\" about model #{index}"
    when 2 then "first line\nsecond line"
    when 3 then "100%% sure"
    when 4 then "列#{column}のコメント"
    end
  end

  def table_comment(index)
    case index % 5
    when 0 then "Table number #{index}"
    when 1 then "テーブル#{index}"
    end
  end

  def table_name_for(name)
    name.underscore.pluralize
  end

  def fk_column(name)
    "#{name.underscore}_id"
  end

  def children_name(link)
    "#{link[:child].underscore.pluralize}_via_#{link[:column].delete_suffix("_id")}"
  end
end
