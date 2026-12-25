require_relative "../commands/users/sign_in_user"

class Margaret < Sinatra::Base
  get "/login" do
    erb :"sessions/new"
  end

  post "/login" do
    user = SignInUser.sign_in(params[:password])
    if user
      session[:user_id] = user.id

      redirect_uri = session.delete(:redirect_to) || "/"
      redirect to(redirect_uri)
    else
      flash.now[:error] = "Wrong pass."
      erb :"sessions/new"
    end
  end

  get "/logout" do
    flash[:success] = "logged out"
    session[:user_id] = nil

    redirect to("/")
  end
end
