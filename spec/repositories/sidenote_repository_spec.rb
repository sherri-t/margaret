require "spec_helper"
require "support/active_record"

app_require "repositories/sidenote_repository"

describe SidenotesRepository do
  describe ".add" do
    it "stores the note and returns its id" do
      id = SidenotesRepository.add("read this later")

      note = Sidenote.find(id)
      expect(note.entry).to eq("read this later")
      expect(note.hidden).to be false
      expect(note.entry_hash).to eq(SidenotesRepository.note_digest("read this later"))
    end

    it "refuses a note that only differs in case or punctuation" do
      SidenotesRepository.add("Read this later!")

      expect(SidenotesRepository.add("read this later")).to be_nil
      expect(Sidenote.count).to eq(1)
    end

    it "stores text containing quotes unchanged" do
      text = "it's a \"note\"'); DROP TABLE sidenotes;--"

      id = SidenotesRepository.add(text)

      expect(Sidenote.find(id).entry).to eq(text)
    end
  end

  describe ".update" do
    it "changes the text and its hash" do
      id = SidenotesRepository.add("first draft")

      SidenotesRepository.update("second draft", id)

      note = Sidenote.find(id)
      expect(note.entry).to eq("second draft")
      expect(note.entry_hash).to eq(SidenotesRepository.note_digest("second draft"))
    end

    it "only changes the note with the given id" do
      id = SidenotesRepository.add("first")
      other = SidenotesRepository.add("other")

      SidenotesRepository.update("changed", "#{id} OR 1=1")

      expect(Sidenote.find(other).entry).to eq("other")
    end
  end

  describe ".hide" do
    it "hides the note without deleting it" do
      id = SidenotesRepository.add("hide me")

      SidenotesRepository.hide(id)

      expect(Sidenote.find(id).hidden).to be true
    end
  end

  describe ".list" do
    it "returns visible notes, oldest first" do
      first = SidenotesRepository.add("first")
      hidden = SidenotesRepository.add("hidden")
      last = SidenotesRepository.add("last")
      SidenotesRepository.hide(hidden)

      expect(SidenotesRepository.list.map(&:id)).to eq([first, last])
    end
  end

  describe ".note_digest" do
    it "ignores case, spacing and punctuation" do
      expect(SidenotesRepository.note_digest("A  note.")).to eq(SidenotesRepository.note_digest("anote"))
    end

    it "accepts nil" do
      expect(SidenotesRepository.note_digest(nil)).to match(/\A[0-9a-f]{64}\z/)
    end
  end
end
