defmodule CampfireBackendWeb.ChannelController do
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
          channels = Chat.list_channels_for_server(server_id)
          
          conn
          |> json(%{channels: channels})
        else
          conn
          |> put_status(:forbidden)
          |> json(%{error: "Access denied"})
        end
    end
  end

  def show(conn, %{"server_id" => server_id, "id" => id}) do
    user = Guardian.Plug.current_resource(conn)
    
    case Chat.get_server(server_id) do
      nil ->
        conn
        |> put_status(:not_found)
        |> json(%{error: "Server not found"})
      server ->
        if Chat.user_member_of_server?(user, server) do
          case Chat.get_channel(id) do
            nil ->
              conn
              |> put_status(:not_found)
              |> json(%{error: "Channel not found"})
            channel ->
              if channel.server_id == server.id do
                messages = Chat.list_messages_for_channel(channel)
                
                conn
                |> json(%{
                  channel: channel,
                  messages: messages
                })
              else
                conn
                |> put_status(:not_found)
                |> json(%{error: "Channel not found"})
              end
          end
        else
          conn
          |> put_status(:forbidden)
          |> json(%{error: "Access denied"})
        end
    end
  end

  def create(conn, %{"server_id" => server_id, "channel" => channel_params}) do
    user = Guardian.Plug.current_resource(conn)
    
    case Chat.get_server(server_id) do
      nil ->
        conn
        |> put_status(:not_found)
        |> json(%{error: "Server not found"})
      server ->
        if server.owner_id == user.id do
          case Chat.create_channel(server, channel_params) do
            {:ok, channel} ->
              conn
              |> put_status(:created)
              |> json(%{channel: channel})
            {:error, changeset} ->
              conn
              |> put_status(:bad_request)
              |> json(%{error: "Failed to create channel", details: changeset.errors})
          end
        else
          conn
          |> put_status(:forbidden)
          |> json(%{error: "Only server owner can create channels"})
        end
    end
  end

  def update(conn, %{"server_id" => server_id, "id" => id, "channel" => channel_params}) do
    user = Guardian.Plug.current_resource(conn)
    
    case Chat.get_server(server_id) do
      nil ->
        conn
        |> put_status(:not_found)
        |> json(%{error: "Server not found"})
      server ->
        if server.owner_id == user.id do
          case Chat.get_channel(id) do
            nil ->
              conn
              |> put_status(:not_found)
              |> json(%{error: "Channel not found"})
            channel ->
              if channel.server_id == server.id do
                case Chat.update_channel(channel, channel_params) do
                  {:ok, channel} ->
                    conn
                    |> json(%{channel: channel})
                  {:error, changeset} ->
                    conn
                    |> put_status(:bad_request)
                    |> json(%{error: "Failed to update channel", details: changeset.errors})
                end
              else
                conn
                |> put_status(:not_found)
                |> json(%{error: "Channel not found"})
              end
          end
        else
          conn
          |> put_status(:forbidden)
          |> json(%{error: "Only server owner can update channels"})
        end
    end
  end

  def delete(conn, %{"server_id" => server_id, "id" => id}) do
    user = Guardian.Plug.current_resource(conn)
    
    case Chat.get_server(server_id) do
      nil ->
        conn
        |> put_status(:not_found)
        |> json(%{error: "Server not found"})
      server ->
        if server.owner_id == user.id do
          case Chat.get_channel(id) do
            nil ->
              conn
              |> put_status(:not_found)
              |> json(%{error: "Channel not found"})
            channel ->
              if channel.server_id == server.id do
                case Chat.delete_channel(channel) do
                  {:ok, _} ->
                    conn
                    |> put_status(:no_content)
                    |> json(%{})
                  {:error, changeset} ->
                    conn
                    |> put_status(:bad_request)
                    |> json(%{error: "Failed to delete channel", details: changeset.errors})
                end
              else
                conn
                |> put_status(:not_found)
                |> json(%{error: "Channel not found"})
              end
          end
        else
          conn
          |> put_status(:forbidden)
          |> json(%{error: "Only server owner can delete channels"})
        end
    end
  end
end