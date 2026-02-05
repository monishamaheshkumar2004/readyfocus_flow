defmodule FocusFlow.Accounts do
  alias FocusFlow.Repo
  alias FocusFlow.Accounts.User

  def authenticate_user(email, password) do
    user = Repo.get_by(User, email: email)
    cond do
      user && Bcrypt.verify_pass(password, user.hashed_password) ->
        {:ok, user}
      true ->
        {:error, :invalid_credentials}
    end
  end
end
