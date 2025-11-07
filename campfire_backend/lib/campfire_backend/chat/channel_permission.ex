defmodule CampfireBackend.Chat.ChannelPermission do
  use Ecto.Schema
  import Ecto.Changeset

  @derive {Jason.Encoder, only: [:id, :channel_id, :role, :can_read, :can_write, :can_manage, :inserted_at, :updated_at]}
  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "channel_permissions" do
    field :role, :string
    field :can_read, :boolean, default: true
    field :can_write, :boolean, default: true
    field :can_manage, :boolean, default: false

    belongs_to :channel, CampfireBackend.Chat.Channel

    timestamps()
  end

  @doc false
  def changeset(channel_permission, attrs) do
    channel_permission
    |> cast(attrs, [:channel_id, :role, :can_read, :can_write, :can_manage])
    |> validate_required([:channel_id, :role])
    |> validate_inclusion(:role, ["owner", "admin", "member"])
    |> unique_constraint([:channel_id, :role])
  end
end