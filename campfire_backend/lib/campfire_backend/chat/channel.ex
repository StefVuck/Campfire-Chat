defmodule CampfireBackend.Chat.Channel do
  use Ecto.Schema
  import Ecto.Changeset

  @derive {Jason.Encoder, only: [:id, :name, :description, :channel_type, :server_id, :required_role, :is_private, :inserted_at, :updated_at]}
  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "channels" do
    field :name, :string
    field :description, :string
    field :channel_type, :string, default: "text"
    field :required_role, :string, default: "member"
    field :is_private, :boolean, default: false

    belongs_to :server, CampfireBackend.Chat.Server
    has_many :messages, CampfireBackend.Chat.Message
    has_many :channel_permissions, CampfireBackend.Chat.ChannelPermission

    timestamps()
  end

  @doc false
  def changeset(channel, attrs) do
    channel
    |> cast(attrs, [:name, :description, :channel_type, :server_id, :required_role, :is_private])
    |> validate_required([:name, :server_id])
    |> validate_length(:name, min: 1, max: 100)
    |> validate_inclusion(:channel_type, ["text", "voice"])
    |> validate_inclusion(:required_role, ["owner", "admin", "member"])
  end
end