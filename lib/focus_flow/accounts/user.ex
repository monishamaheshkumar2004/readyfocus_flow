defmodule FocusFlow.Accounts.User do
  use Ash.Resource,
    data_layer: AshPostgres.DataLayer,
    extensions: [AshAuthentication],
    authorizers: [Ash.Policy.Authorizer],
    domain: FocusFlow.Api

  attributes do
    uuid_primary_key :id
    attribute :email, :ci_string, allow_nil?: false, public?: true
    attribute :hashed_password, :string, allow_nil?: false, sensitive?: true
  end

  authentication do
    domain FocusFlow.Api
    subject_name :user

    strategies do
      password :password do
        identity_field :email
        hashed_password_field :hashed_password
        registration_enabled? true
        register_action_name :register
        sign_in_action_name :sign_in
      end
    end

    tokens do
      enabled? true
      token_resource FocusFlow.Accounts.Token
      require_token_presence_for_authentication? false
      signing_secret fn _, _ ->
        {:ok, Application.fetch_env!(:focus_flow, :token_signing_secret)}
      end
    end
  end

  postgres do
    table "users"
    repo FocusFlow.Repo
  end

  identities do
    identity :unique_email, [:email]
  end

  policies do
    # Allow authentication interactions
    bypass AshAuthentication.Checks.AshAuthenticationInteraction do
      authorize_if always()
    end

    policy action_type(:read) do
      authorize_if AshAuthentication.Checks.AshAuthenticationInteraction
      authorize_if actor_attribute_equals(:id, nil)
      authorize_if relates_to_actor_via(:id)
    end

    policy always() do
      authorize_if relates_to_actor_via(:id)
    end
  end

  actions do
    defaults [:read]

    read :sign_in do
      description "Sign in with email and password"
      argument :email, :ci_string, allow_nil?: false, public?: true
      argument :password, :string, allow_nil?: false, public?: true, sensitive?: true
      prepare {AshAuthentication.Strategy.Password.SignInPreparation, strategy_name: :password}
    end

    create :register do
      accept [:email]
      argument :password, :string, allow_nil?: false, public?: true, sensitive?: true
      argument :password_confirmation, :string, allow_nil?: false, public?: true, sensitive?: true
      validate {AshAuthentication.Strategy.Password.PasswordConfirmationValidation, strategy_name: :password}
      change {AshAuthentication.Strategy.Password.HashPasswordChange, strategy_name: :password}
      change AshAuthentication.GenerateTokenChange
    end
  end
end
