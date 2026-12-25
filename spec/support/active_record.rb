require "active_record"
require "erb"
require "yaml"

db_config = YAML.safe_load(ERB.new(File.read("config/database.yml")).result)
ActiveRecord::Base.establish_connection(db_config["test"])
ActiveRecord::Base.logger = Logger.new("log/test.log")

def need_to_migrate?
  ActiveRecord::Base.connection_pool.migration_context.needs_migration?
end

ActiveRecord::Base.connection_pool.migration_context.migrate if need_to_migrate?

RSpec.configure do |config|
  config.around do |example|
    ActiveRecord::Base.transaction do
      example.run
      raise ActiveRecord::Rollback
    end
  end
end
