defmodule CampfireBackendWeb.ServerController do
  use CampfireBackendWeb, :controller

  alias CampfireBackend.Chat
  alias CampfireBackend.Guardian

  def index(conn, _params) do
    user = Guardian.Plug.current_resource(conn)
    servers = Chat.list_servers_for_user(user)
    
    conn
    |> json(%{servers: servers})
  end

  def show(conn, %{"id" => id}) do
    user = Guardian.Plug.current_resource(conn)
    
    case Chat.get_server(id) do
      nil ->
        conn
        |> put_status(:not_found)
        |> json(%{error: "Server not found"})
      server ->
        if Chat.user_member_of_server?(user, server) do
          channels = Chat.list_channels_for_server(server)
          
          conn
          |> json(%{
            server: server,
            channels: channels
          })
        else
          conn
          |> put_status(:forbidden)
          |> json(%{error: "Access denied"})
        end
    end
  end

  def create(conn, %{"server" => server_params}) do
    user = Guardian.Plug.current_resource(conn)
    
    case Chat.create_server(user, server_params) do
      {:ok, server} ->
        conn
        |> put_status(:created)
        |> json(%{server: server})
      {:error, changeset} ->
        conn
        |> put_status(:bad_request)
        |> json(%{error: "Failed to create server", details: changeset.errors})
    end
  end

  def update(conn, %{"id" => id, "server" => server_params}) do
    user = Guardian.Plug.current_resource(conn)
    
    case Chat.get_server(id) do
      nil ->
        conn
        |> put_status(:not_found)
        |> json(%{error: "Server not found"})
      server ->
        if server.owner_id == user.id do
          case Chat.update_server(server, server_params) do
            {:ok, server} ->
              conn
              |> json(%{server: server})
            {:error, changeset} ->
              conn
              |> put_status(:bad_request)
              |> json(%{error: "Failed to update server", details: changeset.errors})
          end
        else
          conn
          |> put_status(:forbidden)
          |> json(%{error: "Only server owner can update server"})
        end
    end
  end

  def delete(conn, %{"id" => id}) do
    user = Guardian.Plug.current_resource(conn)
    
    case Chat.get_server(id) do
      nil ->
        conn
        |> put_status(:not_found)
        |> json(%{error: "Server not found"})
      server ->
        if server.owner_id == user.id do
          case Chat.delete_server(server) do
            {:ok, _} ->
              conn
              |> put_status(:no_content)
              |> json(%{})
            {:error, changeset} ->
              conn
              |> put_status(:bad_request)
              |> json(%{error: "Failed to delete server", details: changeset.errors})
          end
        else
          conn
          |> put_status(:forbidden)
          |> json(%{error: "Only server owner can delete server"})
        end
    end
  end

  def members(conn, %{"server_id" => server_id}) do
    user = Guardian.Plug.current_resource(conn)
    
    case Chat.get_server(server_id) do
      nil ->
        conn
        |> put_status(:not_found)
        |> json(%{error: "Server not found"})
      server ->
        if Chat.user_member_of_server?(user, server) do
          members = Chat.list_server_members(server_id)
          conn
          |> json(%{members: members})
        else
          conn
          |> put_status(:forbidden)
          |> json(%{error: "Access denied"})
        end
    end
  end

  def add_member(conn, %{"server_id" => server_id} = params) do
    current_user = Guardian.Plug.current_resource(conn)
    
    # Get user_id from either direct parameter or nested JSON
    user_id = params["user_id"] || get_in(params, ["user_id"])
    
    case Chat.get_server(server_id) do
      nil ->
        conn
        |> put_status(:not_found)
        |> json(%{error: "Server not found"})
      server ->
        if server.owner_id == current_user.id do
          case Chat.create_server_member(%{user_id: user_id, server_id: server_id, role: "member"}) do
            {:ok, _member} ->
              # Load the member with user data
              member_with_user = Chat.get_server_member(server_id, user_id)
              |> CampfireBackend.Repo.preload(:user)
              
              conn
              |> put_status(:created)
              |> json(%{member: member_with_user})
            {:error, changeset} ->
              conn
              |> put_status(:bad_request)
              |> json(%{error: "Failed to add member", details: format_changeset_errors(changeset)})
          end
        else
          conn
          |> put_status(:forbidden)
          |> json(%{error: "Only server owner can add members"})
        end
    end
  end

  def remove_member(conn, %{"server_id" => server_id, "user_id" => user_id}) do
    current_user = Guardian.Plug.current_resource(conn)
    
    case Chat.get_server(server_id) do
      nil ->
        conn
        |> put_status(:not_found)
        |> json(%{error: "Server not found"})
      server ->
        current_member = Chat.get_server_member(server_id, current_user.id)
        
        if can_manage_members?(current_member, server) do
          case Chat.get_server_member(server_id, user_id) do
            nil ->
              conn
              |> put_status(:not_found)
              |> json(%{error: "Member not found"})
            member ->
              case Chat.delete_server_member(member) do
                {:ok, _} ->
                  conn
                  |> put_status(:no_content)
                  |> json(%{})
                {:error, changeset} ->
                  conn
                  |> put_status(:bad_request)
                  |> json(%{error: "Failed to remove member", details: changeset.errors})
              end
          end
        else
          conn
          |> put_status(:forbidden)
          |> json(%{error: "Insufficient permissions to remove members"})
        end
    end
  end

  def ban_member(conn, %{"server_id" => server_id, "user_id" => user_id} = params) do
    current_user = Guardian.Plug.current_resource(conn)
    
    case Chat.get_server(server_id) do
      nil ->
        conn
        |> put_status(:not_found)
        |> json(%{error: "Server not found"})
      server ->
        current_member = Chat.get_server_member(server_id, current_user.id)
        
        if can_manage_members?(current_member, server) do
          case Chat.get_server_member(server_id, user_id) do
            nil ->
              conn
              |> put_status(:not_found)
              |> json(%{error: "Member not found"})
            member ->
              reason = params["reason"]
              case Chat.ban_server_member(member, current_user, reason) do
                {:ok, banned_member} ->
                  conn
                  |> json(%{member: banned_member})
                {:error, changeset} ->
                  conn
                  |> put_status(:bad_request)
                  |> json(%{error: "Failed to ban member", details: changeset.errors})
              end
          end
        else
          conn
          |> put_status(:forbidden)
          |> json(%{error: "Insufficient permissions to ban members"})
        end
    end
  end

  def unban_member(conn, %{"server_id" => server_id, "user_id" => user_id}) do
    current_user = Guardian.Plug.current_resource(conn)
    
    case Chat.get_server(server_id) do
      nil ->
        conn
        |> put_status(:not_found)
        |> json(%{error: "Server not found"})
      server ->
        current_member = Chat.get_server_member(server_id, current_user.id)
        
        if can_manage_members?(current_member, server) do
          case Chat.get_server_member(server_id, user_id) do
            nil ->
              conn
              |> put_status(:not_found)
              |> json(%{error: "Member not found"})
            member ->
              case Chat.unban_server_member(member) do
                {:ok, unbanned_member} ->
                  conn
                  |> json(%{member: unbanned_member})
                {:error, changeset} ->
                  conn
                  |> put_status(:bad_request)
                  |> json(%{error: "Failed to unban member", details: changeset.errors})
              end
          end
        else
          conn
          |> put_status(:forbidden)
          |> json(%{error: "Insufficient permissions to unban members"})
        end
    end
  end

  def update_member_role(conn, %{"server_id" => server_id, "user_id" => user_id, "role" => new_role}) do
    current_user = Guardian.Plug.current_resource(conn)
    
    case Chat.get_server(server_id) do
      nil ->
        conn
        |> put_status(:not_found)
        |> json(%{error: "Server not found"})
      server ->
        current_member = Chat.get_server_member(server_id, current_user.id)
        
        if can_manage_roles?(current_member, server, new_role) do
          case Chat.get_server_member(server_id, user_id) do
            nil ->
              conn
              |> put_status(:not_found)
              |> json(%{error: "Member not found"})
            member ->
              case Chat.update_server_member_role(member, new_role) do
                {:ok, updated_member} ->
                  conn
                  |> json(%{member: updated_member})
                {:error, changeset} ->
                  conn
                  |> put_status(:bad_request)
                  |> json(%{error: "Failed to update member role", details: changeset.errors})
              end
          end
        else
          conn
          |> put_status(:forbidden)
          |> json(%{error: "Insufficient permissions to update member roles"})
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

  defp can_manage_members?(member, server) do
    member && (member.role in ["owner", "admin"] || server.owner_id == member.user_id)
  end

  defp can_manage_roles?(member, _server, new_role) do
    unless member do
      false
    else
      case member.role do
        "owner" -> true
        "admin" -> new_role in ["member"]  # Admins can only assign member role
        _ -> false
      end
    end
  end
end