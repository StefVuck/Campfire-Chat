defmodule CampfireBackend.Accounts.User do
  use Ecto.Schema
  import Ecto.Changeset

  @derive {Jason.Encoder, only: [:id, :username, :email, :avatar_url, :status, :description, :emoji_avatar, :display_name, :inserted_at, :updated_at]}
  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "users" do
    field :username, :string
    field :email, :string
    field :password_hash, :string
    field :avatar_url, :string
    field :status, :string, default: "offline"
    field :description, :string
    field :emoji_avatar, :string
    field :display_name, :string
    field :password, :string, virtual: true, redact: true

    has_many :servers, CampfireBackend.Chat.Server, foreign_key: :owner_id
    has_many :messages, CampfireBackend.Chat.Message
    has_many :server_members, CampfireBackend.Chat.ServerMember

    timestamps()
  end

  @doc false
  def changeset(user, attrs) do
    user
    |> cast(attrs, [:username, :email, :password, :avatar_url, :status, :description, :emoji_avatar, :display_name])
    |> validate_required([:username, :email])
    |> validate_length(:username, min: 2, max: 50)
    |> validate_format(:email, ~r/^[^\s]+@[^\s]+\.[^\s]+$/)
    |> validate_length(:password, min: 6, max: 100)
    |> validate_length(:description, max: 500)
    |> validate_length(:display_name, max: 100)
    |> unique_constraint(:username)
    |> unique_constraint(:email)
    |> put_password_hash()
  end
  
  def profile_changeset(user, attrs) do
    user
    |> cast(attrs, [:description, :emoji_avatar, :display_name, :avatar_url])
    |> validate_length(:description, max: 500)
    |> validate_length(:display_name, max: 100)
  end

  defp put_password_hash(%Ecto.Changeset{valid?: true, changes: %{password: password}} = changeset) do
    put_change(changeset, :password_hash, Bcrypt.hash_pwd_salt(password))
  end

  defp put_password_hash(changeset), do: changeset
end