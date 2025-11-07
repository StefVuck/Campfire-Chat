defmodule CampfireBackend.Chat.Message do
  use Ecto.Schema
  import Ecto.Changeset

  @derive {Jason.Encoder, only: [:id, :content, :user_id, :channel_id, :reply_to_id, :inserted_at, :updated_at]}
  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "messages" do
    field :content, :string

    belongs_to :user, CampfireBackend.Accounts.User
    belongs_to :channel, CampfireBackend.Chat.Channel
    belongs_to :reply_to, CampfireBackend.Chat.Message, foreign_key: :reply_to_id

    timestamps()
  end

  @doc false
  def changeset(message, attrs) do
    message
    |> cast(attrs, [:content, :user_id, :channel_id, :reply_to_id])
    |> validate_required([:content, :user_id, :channel_id])
    |> validate_length(:content, min: 1, max: 2000)
  end
end