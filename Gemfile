# Any 3.2 patch release from 3.2.2 up. CI and Docker use the latest 3.2.x,
# because hosted runners only carry the newest patch of each series.
ruby "~> 3.2.2"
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
