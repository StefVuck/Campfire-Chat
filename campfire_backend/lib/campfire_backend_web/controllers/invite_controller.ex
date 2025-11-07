defmodule CampfireBackendWeb.InviteController do
  use CampfireBackendWeb, :controller

  alias CampfireBackend.Chat
  alias CampfireBackend.Guardian

  def index(conn, %{"server_id" => server_id}) do
    user = Guardian.Plug.current_resource(conn)
    
    case Chat.get_server(server_id) do
      nil ->
        conn
        |> put_status(:not_found)
        |> json(%{error: "Server not found"})
      server ->
        if Chat.user_member_of_server?(user, server) do
          invites = Chat.list_server_invites(server_id)
          conn
          |> json(%{invites: invites})
        else
          conn
          |> put_status(:forbidden)
          |> json(%{error: "Access denied"})
        end
    end
  end

  def create(conn, %{"server_id" => server_id, "invite" => invite_params}) do
    user = Guardian.Plug.current_resource(conn)
    
    case Chat.get_server(server_id) do
      nil ->
        conn
        |> put_status(:not_found)
        |> json(%{error: "Server not found"})
      server ->
        if server.owner_id == user.id do
          case Chat.create_server_invite(server, user, invite_params) do
            {:ok, invite} ->
              conn
              |> put_status(:created)
              |> json(%{invite: invite})
            {:error, changeset} ->
              conn
              |> put_status(:bad_request)
              |> json(%{error: "Failed to create invite", details: format_changeset_errors(changeset)})
          end
        else
          conn
          |> put_status(:forbidden)
          |> json(%{error: "Only server owner can create invites"})
        end
    end
  end

  def show(conn, %{"code" => code}) do
    case Chat.get_server_invite_with_server(code) do
      nil ->
        conn
        |> put_status(:not_found)
        |> json(%{error: "Invite not found"})
      invite ->
        conn
        |> json(%{
          invite: invite,
          server: %{
            id: invite.server.id,
            name: invite.server.name,
            description: invite.server.description,
            icon_url: invite.server.icon_url
          }
        })
    end
  end

  def join(conn, %{"code" => code}) do
    user = Guardian.Plug.current_resource(conn)
    
    case Chat.get_server_invite_with_server(code) do
      nil ->
        conn
        |> put_status(:not_found)
        |> json(%{error: "Invite not found"})
      invite ->
        # Check if user is already a member
        if Chat.user_member_of_server?(user, invite.server) do
          conn
          |> json(%{message: "Already a member of this server", server: invite.server})
        else
          case Chat.join_server_by_invite(invite, user) do
            {:ok, member} ->
              # Preload the user association
              member_with_user = CampfireBackend.Repo.preload(member, :user)
              conn
              |> put_status(:created)
              |> json(%{message: "Successfully joined server", member: member_with_user, server: invite.server})
            {:error, :invalid_invite} ->
              conn
              |> put_status(:bad_request)
              |> json(%{error: "Invalid or expired invite"})
            {:error, changeset} ->
              # Handle unique constraint violation (user already member)
              errors = Ecto.Changeset.traverse_errors(changeset, fn {msg, _opts} -> msg end)
              
              if Map.has_key?(errors, :user_id) or Map.has_key?(errors, :server_id) do
                # User is already a member of the server
                conn
                |> json(%{message: "Already a member of this server", server: invite.server})
              else
                conn
                |> put_status(:bad_request)
                |> json(%{error: "Failed to join server", details: format_changeset_errors(changeset)})
              end
          end
        end
    end
  end

  def delete(conn, %{"server_id" => server_id, "id" => invite_id}) do
    user = Guardian.Plug.current_resource(conn)
    
    case Chat.get_server(server_id) do
      nil ->
        conn
        |> put_status(:not_found)
        |> json(%{error: "Server not found"})
      server ->
        if server.owner_id == user.id do
          case Chat.get_server_invite(invite_id) do
            nil ->
              conn
              |> put_status(:not_found)
              |> json(%{error: "Invite not found"})
            invite ->
              case Chat.delete_server_invite(invite) do
                {:ok, _} ->
                  conn
                  |> put_status(:no_content)
                  |> json(%{})
                {:error, changeset} ->
                  conn
                  |> put_status(:bad_request)
                  |> json(%{error: "Failed to delete invite", details: format_changeset_errors(changeset)})
              end
          end
        else
          conn
          |> put_status(:forbidden)
          |> json(%{error: "Only server owner can delete invites"})
        end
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