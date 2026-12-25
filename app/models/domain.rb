require_relative "./application_record"

# A site that stories link to, stored once so cross-posted stories can be
# matched across feeds. `domain` includes the scheme when the URL had one.
class Domain < ApplicationRecord
end
