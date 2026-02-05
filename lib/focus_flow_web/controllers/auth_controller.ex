defmodule FocusFlowWeb.AuthController do
  use FocusFlowWeb, :controller
  use AshAuthentication.Phoenix.Controller

  def success(conn, _activity, user, _token) do
    IO.inspect(user, label: "AUTH_SUCCESS_USER")
    conn = store_in_session(conn, user)
    IO.inspect(get_session(conn), label: "SESSION_AFTER_STORE")
    conn
    |> redirect(to: "/tasks")
  end

  def failure(conn, _activity, reason) do
    IO.inspect(conn.params, label: "AUTH_PARAMS")
    IO.inspect(reason, label: "AUTH_FAILURE_REASON")
    conn
    |> put_flash(:error, "Authentication failed.")
    |> redirect(to: "/sign-in")
  end

  def sign_out(conn, _params) do
    conn
    |> clear_session(:focus_flow)
    |> redirect(to: "/sign-in")
  end
end
