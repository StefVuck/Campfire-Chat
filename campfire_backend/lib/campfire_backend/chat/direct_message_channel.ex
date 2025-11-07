defmodule CampfireBackend.Chat.DirectMessageChannel do
  use Ecto.Schema
  import Ecto.Changeset

  @derive {Jason.Encoder, only: [:id, :user1_id, :user2_id, :last_message_at, :user1, :user2, :inserted_at, :updated_at]}
  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "direct_message_channels" do
    field :last_message_at, :naive_datetime

    belongs_to :user1, CampfireBackend.Accounts.User
    belongs_to :user2, CampfireBackend.Accounts.User
    has_many :direct_messages, CampfireBackend.Chat.DirectMessage, foreign_key: :dm_channel_id

    timestamps()
  end

  @doc false
  def changeset(dm_channel, attrs) do
    dm_channel
    |> cast(attrs, [:user1_id, :user2_id, :last_message_at])
    |> validate_required([:user1_id, :user2_id])
    |> validate_different_users()
    |> unique_constraint([:user1_id, :user2_id])
  end

  defp validate_different_users(changeset) do
    user1_id = get_field(changeset, :user1_id)
    user2_id = get_field(changeset, :user2_id)
    
    if user1_id && user2_id && user1_id == user2_id do
      add_error(changeset, :user2_id, "cannot be the same as user1_id")
    else
      changeset
    end
  end
end