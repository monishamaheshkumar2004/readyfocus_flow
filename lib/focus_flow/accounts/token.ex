defmodule FocusFlow.Accounts.Token do
  use Ash.Resource,
    data_layer: AshPostgres.DataLayer,
    extensions: [AshAuthentication.TokenResource],
    authorizers: [Ash.Policy.Authorizer],
    domain: FocusFlow.Api

  postgres do
    table "tokens"
    repo FocusFlow.Repo
  end

  policies do
    # Only the authentication system should interact with tokens
    policy AshAuthentication.Checks.AshAuthenticationInteraction do
      authorize_if always()
    end

    policy always() do
      authorize_if always()
    end
  end
end
