defmodule FocusFlow.Tasks.Task do
  use Ash.Resource,
    data_layer: AshPostgres.DataLayer,
    notifiers: [Ash.Notifier.PubSub],
    authorizers: [Ash.Policy.Authorizer],
    domain: FocusFlow.Api,
    primary_read_warning?: false

  import Ash.Resource.Change.Builtins

  pub_sub do
    module(FocusFlowWeb.Endpoint)
    prefix("tasks")
    broadcast_type(:phoenix_broadcast)

    publish(:create, ["created", :user_id])
    publish(:update, ["updated", :user_id])
    publish(:destroy, ["destroyed", :user_id])
  end

  postgres do
    table("tasks")
    repo(FocusFlow.Repo)
  end

  attributes do
    uuid_primary_key(:id)
    attribute(:title, :string, allow_nil?: false, public?: true)
    attribute(:completed, :boolean, default: false, public?: true)
    attribute(:priority, :string, default: "2", public?: true)
    attribute(:location, FocusFlow.Types.Point, public?: true)
  end

  relationships do
    belongs_to :user, FocusFlow.Accounts.User do
      allow_nil?(false)
      public?(true)
    end
  end

  policies do
    # 🔒 Allow any logged-in user to create a task
    # (The 'relate_actor' in the action ensures it's linked to them)
    policy action_type(:create) do
      authorize_if(actor_present())
    end

    # 🔓 Only allow users to read/update/destroy their own tasks
    policy action_type([:read, :update, :destroy]) do
      authorize_if(relates_to_actor_via(:user))
    end
  end

  actions do
    read :read do
      primary?(true)
      prepare(build(sort: [priority: :asc, title: :asc]))
    end

    create :create do
      primary?(true)
      accept([:title, :completed, :priority, :location])
      change(relate_actor(:user))
    end

    update :update do
      primary?(true)
      accept([:completed, :title, :priority, :location])
    end

    destroy :destroy do
      primary?(true)
    end
  end
end
