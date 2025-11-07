defmodule CampfireBackendWeb.Router do
  use CampfireBackendWeb, :router

  pipeline :api do
    plug :accepts, ["json"]
  end

  pipeline :authenticated do
    plug Guardian.Plug.VerifyHeader, module: CampfireBackend.Guardian
    plug Guardian.Plug.LoadResource, module: CampfireBackend.Guardian
    plug Guardian.Plug.EnsureAuthenticated, module: CampfireBackend.Guardian, error_handler: CampfireBackend.Guardian.ErrorHandler
  end

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :protect_from_forgery
    plug :put_secure_browser_headers
  end

  scope "/", CampfireBackendWeb do
    pipe_through :browser
    get "/", PageController, :home
    get "/test", PageController, :home
    get "/simple", TestController, :simple
    get "/debug", TestController, :debug
  end

  scope "/api", CampfireBackendWeb do
    pipe_through :api
    
    post "/auth/login", AuthController, :login
    post "/auth/register", AuthController, :register
    
    # Test route
    get "/test", TestController, :test
    
    # Public invite routes (no authentication required)
    get "/invites/:code", InviteController, :show
  end
  
  scope "/api", CampfireBackendWeb do
    pipe_through [:api, :authenticated]
    
    get "/auth/me", AuthController, :me
    
    # User routes - put specific routes before parameterized ones
    get "/users/search", AuthController, :search_user
    get "/users/me", UserController, :me
    put "/users/me/profile", UserController, :update_profile
    get "/users/:id", UserController, :show
    
    # Server routes
    resources "/servers", ServerController, except: [:new, :edit] do
      resources "/channels", ChannelController, except: [:new, :edit]
      get "/members", ServerController, :members
      post "/members", ServerController, :add_member
      delete "/members/:user_id", ServerController, :remove_member
      post "/members/:user_id/ban", ServerController, :ban_member
      post "/members/:user_id/unban", ServerController, :unban_member
      put "/members/:user_id/role", ServerController, :update_member_role
      resources "/invites", InviteController, only: [:index, :create, :delete]
    end
    
    # Message routes
    resources "/messages", MessageController, only: [:index, :create]
    
    # Direct message routes
    resources "/direct_messages", DirectMessageController, only: [:index, :show, :create]
    post "/direct_messages/reply", DirectMessageController, :create_with_reply
    post "/direct_messages/:id/read", DirectMessageController, :mark_as_read
    post "/direct_messages/:id/mark_channel_read", DirectMessageController, :mark_channel_as_read
    
    # Authenticated invite routes
    post "/invites/:code/join", InviteController, :join
  end

  # Enable LiveDashboard and Swoosh mailbox preview in development
  if Application.compile_env(:campfire_backend, :dev_routes) do
    # If you want to use the LiveDashboard in production, you should put
    # it behind authentication and allow only admins to access it.
    # If your application does not have an admins-only section yet,
    # you can use Plug.BasicAuth to set up some basic authentication
    # as long as you are also using SSL (which you should anyway).
    import Phoenix.LiveDashboard.Router

    scope "/dev" do
      pipe_through [:fetch_session, :protect_from_forgery]

      live_dashboard "/dashboard", metrics: CampfireBackendWeb.Telemetry
      forward "/mailbox", Plug.Swoosh.MailboxPreview
    end
  end
end
