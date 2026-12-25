require_relative "../repositories/sidenote_repository"
require 'json'
class Margaret < Sinatra::Base

  #Feed(id: integer, name: string, url: text, last_fetched: datetime, created_at: datetime, updated_at: datetime, status: integer, group_id: integer)
  get "/sidenotes" do
    @sidenotes=SidenotesRepository.list
    json @sidenotes.as_json
  end
  post "/sidenotes/add" do
    @id=SidenotesRepository.add(params[:sidenote])
    json :sidenoteid=> @id
  end
  post "/sidenotes/update" do
    SidenotesRepository.update(params[:sidenote],params[:id])
    json ok: true
  end
  post "/sidenotes/hide" do
    SidenotesRepository.hide(params[:id])
    json ok: true
  end
end
