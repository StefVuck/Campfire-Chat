defmodule CampfireBackendWeb.MessageController do
  use CampfireBackendWeb, :controller

  alias CampfireBackend.Chat
  alias CampfireBackend.Guardian

  def index(conn, %{"channel_id" => channel_id}) do
    user = Guardian.Plug.current_resource(conn)
    
    case Chat.get_channel(channel_id) do
      nil ->
        conn
        |> put_status(:not_found)
        |> json(%{error: "Channel not found"})
      channel ->
        server = Chat.get_server(channel.server_id)
        
        if Chat.user_member_of_server?(user, server) do
          messages = Chat.list_messages_for_channel(channel)
          
          conn
          |> json(%{messages: messages})
        else
          conn
          |> put_status(:forbidden)
          |> json(%{error: "Access denied"})
        end
    end
  end

  def create(conn, %{"channel_id" => channel_id, "message" => message_params}) do
    user = Guardian.Plug.current_resource(conn)
    
    case Chat.get_channel(channel_id) do
      nil ->
        conn
        |> put_status(:not_found)
        |> json(%{error: "Channel not found"})
      channel ->
        server = Chat.get_server(channel.server_id)
        
        if Chat.user_member_of_server?(user, server) && Chat.user_can_write_to_channel?(user, channel) do
          message_params = message_params
          |> Map.put("user_id", user.id)
          |> Map.put("channel_id", channel.id)
          
          case Chat.create_message(message_params) do
            {:ok, message} ->
              # Load message with user and reply_to data
              message_with_data = message |> CampfireBackend.Repo.preload([:user, :reply_to])
              
              # Broadcast the message to all channel subscribers
              CampfireBackendWeb.Endpoint.broadcast!(
                "room:#{channel.name}",
                "new_message",
                %{
                  id: message.id,
                  content: message.content,
                  user: %{
                    id: user.id,
                    username: user.username,
                    display_name: user.display_name,
                    emoji_avatar: user.emoji_avatar
                  },
                  reply_to: if(message.reply_to_id, do: %{
                    id: message_with_data.reply_to.id,
                    content: message_with_data.reply_to.content,
                    user: %{
                      id: message_with_data.reply_to.user.id,
                      username: message_with_data.reply_to.user.username
                    }
                  }, else: nil),
                  inserted_at: message.inserted_at
                }
              )
              
              conn
              |> put_status(:created)
              |> json(%{message: message_with_data})
            {:error, changeset} ->
              conn
              |> put_status(:bad_request)
              |> json(%{error: "Failed to create message", details: changeset.errors})
          end
        else
          conn
          |> put_status(:forbidden)
          |> json(%{error: "Access denied or insufficient permissions"})
        end
    end
  end
end