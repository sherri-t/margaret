require_relative "../models/sidenote"
require 'digest'

class SidenotesRepository

  def self.list
    Sidenote.order(:id).where(hidden: false)
  end
  def self.save(sidenote)
    sidenote.entry_hash=note_digest(sidenote.entry)
    sidenote.save
  end
  def self.add(sidenote,story_ids=[])
    sidenote_id=Sidenote.create(story_ids: story_ids,entry: sidenote,hidden: false,entry_hash:note_digest(sidenote))
    return sidenote_id.id
  end
  def self.update(sidenote,sidenoteId)
    Sidenote.where(id: sidenoteId).update_all(entry: sidenote, entry_hash: note_digest(sidenote))
  end
  def self.hide(sidenoteId)
    Sidenote.where(id: sidenoteId).update_all(hidden: true)
  end
  def self.note_digest(sidenote)
  	cleaned_note=(sidenote.to_s.downcase).gsub(/[^a-z0-9]{1,}/, '')
  	sidenote_digest=Digest::SHA2.new(256).hexdigest cleaned_note
  end
end
