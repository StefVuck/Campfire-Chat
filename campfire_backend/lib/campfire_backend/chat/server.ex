defmodule CampfireBackend.Chat.Server do
  use Ecto.Schema
  import Ecto.Changeset

  @derive {Jason.Encoder, only: [:id, :name, :description, :icon_url, :owner_id, :inserted_at, :updated_at]}
  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "servers" do
    field :name, :string
    field :description, :string
    field :icon_url, :string

    belongs_to :owner, CampfireBackend.Accounts.User, foreign_key: :owner_id
    has_many :channels, CampfireBackend.Chat.Channel
    has_many :server_members, CampfireBackend.Chat.ServerMember

    timestamps()
  end

  @doc false
  def changeset(server, attrs) do
    server
    |> cast(attrs, [:name, :description, :icon_url, :owner_id])
    |> validate_required([:name, :owner_id])
    |> validate_length(:name, min: 1, max: 100)
  end
end