defmodule CampfireBackend.Chat.ServerMember do
  use Ecto.Schema
  import Ecto.Changeset

  @derive {Jason.Encoder, only: [:id, :role, :joined_at, :user_id, :server_id, :user, :banned_at, :banned_by_id, :banned_reason, :muted_until, :inserted_at, :updated_at]}
  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "server_members" do
    field :role, :string, default: "member"
    field :joined_at, :naive_datetime
    field :banned_at, :naive_datetime
    field :banned_reason, :string
    field :muted_until, :naive_datetime

    belongs_to :user, CampfireBackend.Accounts.User
    belongs_to :server, CampfireBackend.Chat.Server
    belongs_to :banned_by, CampfireBackend.Accounts.User

    timestamps()
  end

  @doc false
  def changeset(server_member, attrs) do
    server_member
    |> cast(attrs, [:role, :joined_at, :user_id, :server_id, :banned_at, :banned_by_id, :banned_reason, :muted_until])
    |> validate_required([:user_id, :server_id])
    |> validate_inclusion(:role, ["owner", "admin", "member"])
    |> unique_constraint([:user_id, :server_id])
  end
  
  def ban_changeset(server_member, attrs) do
    server_member
    |> cast(attrs, [:banned_at, :banned_by_id, :banned_reason])
    |> validate_required([:banned_at, :banned_by_id])
    |> validate_length(:banned_reason, max: 500)
  end
  
  def unban_changeset(server_member, _attrs) do
    server_member
    |> cast(%{banned_at: nil, banned_by_id: nil, banned_reason: nil}, [:banned_at, :banned_by_id, :banned_reason])
  end
end