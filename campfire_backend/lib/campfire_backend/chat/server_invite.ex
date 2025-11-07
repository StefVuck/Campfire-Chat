defmodule CampfireBackend.Chat.ServerInvite do
  use Ecto.Schema
  import Ecto.Changeset

  @derive {Jason.Encoder, only: [:id, :code, :uses, :max_uses, :expires_at, :created_by_id, :server_id, :inserted_at, :updated_at]}
  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "server_invites" do
    field :code, :string
    field :uses, :integer, default: 0
    field :max_uses, :integer, default: 0
    field :expires_at, :naive_datetime

    belongs_to :created_by, CampfireBackend.Accounts.User, foreign_key: :created_by_id
    belongs_to :server, CampfireBackend.Chat.Server

    timestamps()
  end

  @doc false
  def changeset(server_invite, attrs) do
    server_invite
    |> cast(attrs, [:code, :uses, :max_uses, :expires_at, :created_by_id, :server_id])
    |> put_code_if_missing()
    |> validate_required([:code, :created_by_id, :server_id])
    |> validate_number(:uses, greater_than_or_equal_to: 0)
    |> validate_number(:max_uses, greater_than_or_equal_to: 0)
    |> unique_constraint(:code)
  end

  defp put_code_if_missing(changeset) do
    if get_field(changeset, :code) do
      changeset
    else
      put_change(changeset, :code, generate_invite_code())
    end
  end

  defp generate_invite_code do
    :crypto.strong_rand_bytes(8)
    |> Base.url_encode64()
    |> String.replace(~r/[^A-Za-z0-9]/, "")
    |> String.slice(0, 8)
  end
end