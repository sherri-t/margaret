ruby_version_file = File.expand_path(".ruby-version", __dir__)
ruby File.read(ruby_version_file).chomp if File.readable?(ruby_version_file)
source "https://rubygems.org"

group :production do
  gem "unicorn"
end

group :development do
  gem "rubocop", require: false
end

group :development, :test do
  gem "capybara"
  gem "faker"
  gem "pry-byebug"
  gem "rack-test"
  gem "rspec"
  gem "rspec-html-matchers"
  gem "simplecov", require: false
  gem "timecop"
end

gem "activerecord", "~> 8.0"
gem "bcrypt"
gem "delayed_job"
gem "delayed_job_active_record"
gem "feedbag"
gem "feedjira"
gem "httparty"
gem "i18n"
gem "loofah"
gem "nokogiri"
gem "pg"
gem "pg_search"
gem "rack-protection"
gem "racksh"
gem "rackup"
gem "rack-ssl"
gem "rake"
gem "sass"
gem "sinatra", "~> 4.2"
gem "sinatra-activerecord"
gem "sinatra-contrib"
gem "sinatra-flash"
gem "sprockets"
gem "sprockets-helpers"
gem "thread"
gem "uglifier"
gem "webrick"
gem "will_paginate"
gem "xml-simple"
