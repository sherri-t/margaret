class MigrationStatus
  attr_reader :migrator

  def initialize(migrator = ActiveRecord::Base.connection_pool.migration_context)
    @migrator = migrator
  end

  def pending_migrations
    current_version = migrator.current_version

    migrator.migrations
            .select { |m| current_version < m.version }
            .map { |m| "#{m.name} - #{m.version}" }
  end
end
