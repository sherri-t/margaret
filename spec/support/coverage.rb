require "simplecov"

SimpleCov.start("test_frameworks") do
  group("Commands", "app/commands")
  group("Controllers", "app/controllers")
  group("Fever API", "app/fever_api")
  group("Helpers", "app/helpers")
  group("Models", "app/models")
  group("Repositories", "app/repositories")
  group("Tasks", "app/tasks")
  group("Utils", "app/utils")
end
