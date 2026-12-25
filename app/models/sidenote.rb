require_relative "./application_record"

class Sidenote < ApplicationRecord
	validates_uniqueness_of :entry_hash

  def as_fever_json
    { id: id, entry: entry }
  end
end
