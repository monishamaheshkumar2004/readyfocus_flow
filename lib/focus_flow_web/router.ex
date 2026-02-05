defmodule FocusFlowWeb.Router do
  use FocusFlowWeb, :router
  use AshAuthentication.Phoenix.Router

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :put_root_layout, html: {FocusFlowWeb.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
    plug :load_from_session, otp_app: :focus_flow
    

  end

  pipeline :api do
    plug :accepts, ["json"]
  end

  scope "/", FocusFlowWeb do
    pipe_through :browser

    get "/", PageController, :home



    ash_authentication_live_session :authenticated_tasks, otp_app: :focus_flow do
      live "/tasks", TasksLive
    end

    sign_out_route AuthController

    auth_routes AuthController, FocusFlow.Accounts.User, path: "/auth"
    
    live "/sign-in", SignInLive

    sign_in_route register_path: "/register", 
                  auth_routes_prefix: "/auth"
  end

  if Application.compile_env(:focus_flow, :dev_routes) do
    import Phoenix.LiveDashboard.Router

    scope "/dev" do
      pipe_through :browser

      live_dashboard "/dashboard", metrics: FocusFlowWeb.Telemetry
      forward "/mailbox", Plug.Swoosh.MailboxPreview
    end
  end
end
