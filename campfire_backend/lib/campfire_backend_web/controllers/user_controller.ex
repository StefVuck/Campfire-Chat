defmodule CampfireBackendWeb.UserController do
  use CampfireBackendWeb, :controller

  alias CampfireBackend.{Guardian, Accounts}

  def me(conn, _params) do
    user = Guardian.Plug.current_resource(conn)
    
    conn
    |> json(%{user: user})
  end

  def update_profile(conn, %{"profile" => profile_params}) do
    user = Guardian.Plug.current_resource(conn)
    
    case Accounts.update_user_profile(user, profile_params) do
      {:ok, user} ->
        conn
        |> json(%{user: user})
      {:error, changeset} ->
        conn
        |> put_status(:bad_request)
        |> json(%{error: "Failed to update profile", details: changeset.errors})
    end
  end

  def show(conn, %{"id" => user_id}) do
    case Accounts.get_user(user_id) do
      nil ->
        conn
        |> put_status(:not_found)
        |> json(%{error: "User not found"})
      user ->
        # Return public profile information
        public_user = %{
          id: user.id,
          username: user.username,
          display_name: user.display_name,
          emoji_avatar: user.emoji_avatar,
          avatar_url: user.avatar_url,
          description: user.description,
          status: user.status
        }
        
        conn
        |> json(%{user: public_user})
    end
  end

  def search(conn, %{"username" => username}) do
    case Accounts.find_user_by_username(username) do
      nil ->
        conn
        |> put_status(:not_found)
        |> json(%{error: "User not found"})
      user ->
        # Return minimal user information for search results
        search_result = %{
          id: user.id,
          username: user.username,
          display_name: user.display_name,
          emoji_avatar: user.emoji_avatar,
          avatar_url: user.avatar_url
        }
        
        conn
        |> json(%{user: search_result})
    end
  end
end