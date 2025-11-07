defmodule CampfireBackendWeb.DirectMessageController do
  use CampfireBackendWeb, :controller

  alias CampfireBackend.{Chat, Guardian, Accounts}

  def index(conn, _params) do
    user = Guardian.Plug.current_resource(conn)
    dm_channels = Chat.list_dm_channels_for_user(user.id)
    
    # Convert to maps with unread_count included
    dm_channels_with_unread = dm_channels
    |> Enum.map(fn dm_channel ->
      unread_count = Map.get(dm_channel, :unread_count, 0)
      
      %{
        id: dm_channel.id,
        user1_id: dm_channel.user1_id,
        user2_id: dm_channel.user2_id,
        last_message_at: dm_channel.last_message_at,
        user1: dm_channel.user1,
        user2: dm_channel.user2,
        unread_count: unread_count,
        inserted_at: dm_channel.inserted_at,
        updated_at: dm_channel.updated_at
      }
    end)
    
    conn
    |> json(%{dm_channels: dm_channels_with_unread})
  end

  def show(conn, %{"id" => dm_channel_id}) do
    user = Guardian.Plug.current_resource(conn)
    
    # Get the DM channel by ID with preloaded associations
    case CampfireBackend.Repo.get(CampfireBackend.Chat.DirectMessageChannel, dm_channel_id) do
      nil ->
        conn
        |> put_status(:not_found)
        |> json(%{error: "DM channel not found"})
      dm_channel ->
        # Check if user is part of this DM channel
        if dm_channel.user1_id == user.id or dm_channel.user2_id == user.id do
          messages = Chat.list_direct_messages(dm_channel.id)
          dm_channel_with_users = dm_channel |> CampfireBackend.Repo.preload([:user1, :user2])
          
          conn
          |> json(%{
            dm_channel: dm_channel_with_users,
            messages: messages
          })
        else
          conn
          |> put_status(:forbidden)
          |> json(%{error: "Access denied"})
        end
    end
  end

  def create(conn, params) do
    receiver_id = params["receiver_id"]
    content = params["content"]
    sender = Guardian.Plug.current_resource(conn)
    
    cond do
      is_nil(receiver_id) ->
        conn
        |> put_status(:bad_request)
        |> json(%{error: "receiver_id is required"})
      is_nil(content) ->
        conn
        |> put_status(:bad_request)
        |> json(%{error: "content is required"})
      true ->
        case Accounts.get_user(receiver_id) do
          nil ->
            conn
            |> put_status(:not_found)
            |> json(%{error: "User not found"})
          receiver ->
            case Chat.get_or_create_dm_channel(sender.id, receiver.id) do
              {:ok, dm_channel} ->
                case Chat.create_direct_message(%{
                  content: content,
                  sender_id: sender.id,
                  receiver_id: receiver.id,
                  dm_channel_id: dm_channel.id
                }) do
                  {:ok, dm} ->
                    dm_with_user = dm |> CampfireBackend.Repo.preload([:sender, :receiver, :reply_to])
                    
                    conn
                    |> put_status(:created)
                    |> json(%{direct_message: dm_with_user})
                  {:error, changeset} ->
                    conn
                    |> put_status(:bad_request)
                    |> json(%{error: "Failed to send message", details: changeset.errors})
                end
              {:error, changeset} ->
                conn
                |> put_status(:bad_request)
                |> json(%{error: "Failed to create DM channel", details: changeset.errors})
            end
        end
    end
  end

  def create_with_reply(conn, params) do
    receiver_id = params["receiver_id"]
    content = params["content"]
    reply_to_id = params["reply_to_id"]
    sender = Guardian.Plug.current_resource(conn)
    
    case Accounts.get_user(receiver_id) do
      nil ->
        conn
        |> put_status(:not_found)
        |> json(%{error: "User not found"})
      receiver ->
        case Chat.get_or_create_dm_channel(sender.id, receiver.id) do
          {:ok, dm_channel} ->
            case Chat.create_direct_message(%{
              content: content,
              sender_id: sender.id,
              receiver_id: receiver.id,
              dm_channel_id: dm_channel.id,
              reply_to_id: reply_to_id
            }) do
              {:ok, dm} ->
                dm_with_user = dm |> CampfireBackend.Repo.preload([:sender, :receiver, :reply_to])
                
                conn
                |> put_status(:created)
                |> json(%{direct_message: dm_with_user})
              {:error, changeset} ->
                conn
                |> put_status(:bad_request)
                |> json(%{error: "Failed to send message", details: changeset.errors})
            end
          {:error, changeset} ->
            conn
            |> put_status(:bad_request)
            |> json(%{error: "Failed to create DM channel", details: changeset.errors})
        end
    end
  end

  def mark_as_read(conn, %{"id" => dm_id}) do
    user = Guardian.Plug.current_resource(conn)
    
    case Chat.mark_dm_as_read(dm_id, user.id) do
      {:ok, _} ->
        conn
        |> json(%{success: true})
      {:error, :unauthorized} ->
        conn
        |> put_status(:forbidden)
        |> json(%{error: "Not authorized to mark this message as read"})
      {:error, changeset} ->
        conn
        |> put_status(:bad_request)
        |> json(%{error: "Failed to mark message as read", details: changeset.errors})
    end
  end

  def mark_channel_as_read(conn, %{"id" => dm_channel_id}) do
    user = Guardian.Plug.current_resource(conn)
    
    case Chat.mark_dm_channel_as_read(dm_channel_id, user.id) do
      {count, _} when count >= 0 ->
        conn
        |> json(%{success: true, marked_read: count})
      {:error, reason} ->
        conn
        |> put_status(:bad_request)
        |> json(%{error: "Failed to mark channel as read", details: reason})
    end
  end
end