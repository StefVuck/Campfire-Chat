defmodule CampfireBackendWeb.AuthController do
  use CampfireBackendWeb, :controller

  alias CampfireBackend.Accounts
  alias CampfireBackend.Guardian

  def login(conn, %{"email" => email, "password" => password}) do
    case Guardian.authenticate(email, password) do
      {:ok, user, token} ->
        conn
        |> put_status(:ok)
        |> json(%{
          success: true,
          user: %{
            id: user.id,
            email: user.email,
            username: user.username
          },
          token: token
        })
      {:error, :unauthorized} ->
        conn
        |> put_status(:unauthorized)
        |> json(%{error: "Invalid credentials"})
    end
  end

  def register(conn, %{"email" => email, "password" => password, "username" => username}) do
    case Accounts.create_user(%{email: email, password: password, username: username}) do
      {:ok, user} ->
        case Guardian.create_token(user) do
          {:ok, user, token} ->
            conn
            |> put_status(:created)
            |> json(%{
              success: true,
              user: %{
                id: user.id,
                email: user.email,
                username: user.username
              },
              token: token
            })
          {:error, _} ->
            conn
            |> put_status(:internal_server_error)
            |> json(%{error: "Failed to create authentication token"})
        end
      {:error, changeset} ->
        conn
        |> put_status(:bad_request)
        |> json(%{error: "Registration failed", details: format_changeset_errors(changeset)})
    end
  end

  def me(conn, _params) do
    user = Guardian.Plug.current_resource(conn)
    
    conn
    |> json(%{
      user: %{
        id: user.id,
        email: user.email,
        username: user.username
      }
    })
  end

  def search_user(conn, %{"email" => email}) do
    case Accounts.get_user_by_email(email) do
      nil ->
        conn
        |> put_status(:not_found)
        |> json(%{error: "User not found"})
      user ->
        conn
        |> json(%{
          user: %{
            id: user.id,
            email: user.email,
            username: user.username
          }
        })
    end
  end

  def search_user(conn, %{"username" => username}) do
    case Accounts.get_user_by_username(username) do
      nil ->
        conn
        |> put_status(:not_found)
        |> json(%{error: "User not found"})
      user ->
        conn
        |> json(%{
          user: %{
            id: user.id,
            email: user.email,
            username: user.username,
            display_name: user.display_name,
            emoji_avatar: user.emoji_avatar
          }
        })
    end
  end

  defp format_changeset_errors(changeset) do
    Ecto.Changeset.traverse_errors(changeset, fn {msg, opts} ->
      Enum.reduce(opts, msg, fn {key, value}, acc ->
        String.replace(acc, "%{#{key}}", to_string(value))
      end)
    end)
  end
end