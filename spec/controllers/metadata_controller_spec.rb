require "spec_helper"
require "support/active_record"

app_require "controllers/metadata_controller"

describe "MetadataController" do
  describe "GET /sidenotes" do
    it "returns the visible notes as JSON" do
      SidenotesRepository.add("keep")
      SidenotesRepository.hide(SidenotesRepository.add("gone"))

      get "/sidenotes"

      expect(last_response).to be_ok
      expect(JSON.parse(last_response.body).map { |note| note["entry"] }).to eq(["keep"])
    end
  end

  describe "POST /sidenotes/add" do
    it "stores the note and returns its id" do
      post "/sidenotes/add", sidenote: "a new note"

      id = JSON.parse(last_response.body)["sidenoteid"]
      expect(Sidenote.find(id).entry).to eq("a new note")
    end
  end

  describe "POST /sidenotes/update" do
    it "changes the note" do
      id = SidenotesRepository.add("before")

      post "/sidenotes/update", sidenote: "after", id: id

      expect(last_response).to be_ok
      expect(Sidenote.find(id).entry).to eq("after")
    end
  end

  describe "POST /sidenotes/hide" do
    it "hides the note" do
      id = SidenotesRepository.add("before")

      post "/sidenotes/hide", id: id

      expect(last_response).to be_ok
      expect(Sidenote.find(id).hidden).to be true
    end
  end
end
