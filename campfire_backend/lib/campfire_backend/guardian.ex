defmodule CampfireBackend.Guardian do
  use Guardian, otp_app: :campfire_backend

  alias CampfireBackend.Accounts

  def subject_for_token(%{id: id}, _claims) do
    {:ok, to_string(id)}
  end

  def subject_for_token(_, _) do
    {:error, :reason_for_error}
  end

  def resource_from_claims(%{"sub" => id}) do
    case Accounts.get_user!(id) do
      nil -> {:error, :resource_not_found}
      user -> {:ok, user}
    end
  end

  def resource_from_claims(_claims) do
    {:error, :reason_for_error}
  end

  def authenticate(email, password) do
    case Accounts.authenticate_user(email, password) do
      {:ok, user} ->
        create_token(user)
      {:error, _reason} ->
        {:error, :unauthorized}
    end
  end

  def create_token(user) do
    {:ok, token, _claims} = encode_and_sign(user)
    {:ok, user, token}
  end
end