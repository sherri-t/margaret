require "active_record"
require "erb"
require "yaml"

db_config = YAML.safe_load(ERB.new(File.read("config/database.yml")).result)
ActiveRecord::Base.establish_connection(db_config["test"])
ActiveRecord::Base.logger = Logger.new("log/test.log")

def need_to_migrate?
  ActiveRecord::Base.connection_pool.migration_context.needs_migration?
end

if need_to_migrate?
  ActiveRecord::Base.connection_pool.migration_context.migrate

  # Some older migrations load the Story model, which caches its column list
  # as it stood at that point. On a fresh database (CI) the later columns
  # would then be invisible for the rest of the run.
  ActiveRecord::Base.connection_pool.schema_cache.clear!
  ActiveRecord::Base.descendants.each(&:reset_column_information)
end

RSpec.configure do |config|
  config.around do |example|
    ActiveRecord::Base.transaction do
      example.run
      raise ActiveRecord::Rollback
    end
  end
end
