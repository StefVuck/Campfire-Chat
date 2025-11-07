defmodule CampfireBackend.Chat.DirectMessage do
  use Ecto.Schema
  import Ecto.Changeset

  @derive {Jason.Encoder, only: [:id, :content, :sender_id, :receiver_id, :dm_channel_id, :reply_to_id, :read_at, :sender, :receiver, :reply_to, :inserted_at, :updated_at]}
  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "direct_messages" do
    field :content, :string
    field :read_at, :naive_datetime

    belongs_to :sender, CampfireBackend.Accounts.User
    belongs_to :receiver, CampfireBackend.Accounts.User
    belongs_to :dm_channel, CampfireBackend.Chat.DirectMessageChannel
    belongs_to :reply_to, CampfireBackend.Chat.DirectMessage

    timestamps()
  end

  @doc false
  def changeset(direct_message, attrs) do
    direct_message
    |> cast(attrs, [:content, :sender_id, :receiver_id, :dm_channel_id, :reply_to_id, :read_at])
    |> validate_required([:content, :sender_id, :receiver_id, :dm_channel_id])
    |> validate_length(:content, min: 1, max: 2000)
    |> validate_different_users()
  end

  defp validate_different_users(changeset) do
    sender_id = get_field(changeset, :sender_id)
    receiver_id = get_field(changeset, :receiver_id)
    
    if sender_id && receiver_id && sender_id == receiver_id do
      add_error(changeset, :receiver_id, "cannot be the same as sender_id")
    else
      changeset
    end
  end
end