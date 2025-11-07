defmodule CampfireBackendWeb.ServerChannel do
  use CampfireBackendWeb, :channel

  alias CampfireBackend.Chat

  @impl true
  def join("server:" <> server_id, payload, socket) do
    user = socket.assigns[:user]
    
    if user && authorized?(user, server_id) do
      # Check if user is a member of this server, if not, try to add them
      case Chat.get_server_member(server_id, user.id) do
        nil ->
          # Try to add user as a member automatically for public servers
          case Chat.create_server_member(%{user_id: user.id, server_id: server_id, role: "member"}) do
            {:ok, _member} ->
              {:ok, assign(socket, :server_id, server_id)}
            {:error, _} ->
              {:error, %{reason: "not_a_member"}}
          end
        _member ->
          {:ok, assign(socket, :server_id, server_id)}
      end
    else
      {:error, %{reason: "unauthorized"}}
    end
  end

  @impl true
  def handle_in("ping", payload, socket) do
    {:reply, {:ok, payload}, socket}
  end

  @impl true
  def handle_in("join_channel", %{"channel_id" => channel_id}, socket) do
    user = socket.assigns[:user]
    # Verify channel belongs to this server
    case Chat.get_channel(channel_id) do
      nil ->
        {:reply, {:error, %{reason: "channel_not_found"}}, socket}
      channel ->
        if channel.server_id == socket.assigns.server_id do
          # Check if user can access this channel
          if Chat.user_can_access_channel?(user, channel) do
            socket = assign(socket, :channel_id, channel_id)
            # Load recent messages for the channel with user associations
            messages = Chat.get_channel_messages(channel_id)
            messages_with_users = CampfireBackend.Repo.preload(messages, :user)
            {:reply, {:ok, %{channel: channel, messages: messages_with_users}}, socket}
          else
            {:reply, {:error, %{reason: "channel_access_denied"}}, socket}
          end
        else
          {:reply, {:error, %{reason: "channel_not_in_server"}}, socket}
        end
    end
  end

  @impl true
  def handle_in("new_message", %{"body" => body, "channel_id" => channel_id} = payload, socket) do
    user = socket.assigns[:user]
    server_id = socket.assigns[:server_id]
    reply_to_id = payload["reply_to_id"]
    
    # Verify channel belongs to this server
    case Chat.get_channel(channel_id) do
      nil ->
        {:reply, {:error, %{reason: "channel_not_found"}}, socket}
      channel ->
        if channel.server_id == server_id do
          # Check if user can write to this channel
          if Chat.user_can_write_to_channel?(user, channel) do
            # Create message in database
            message_attrs = %{
              content: body,
              user_id: user.id,
              channel_id: channel_id
            }
            
            # Add reply_to_id if provided
            message_attrs = if reply_to_id, do: Map.put(message_attrs, :reply_to_id, reply_to_id), else: message_attrs
            
            case Chat.create_message(message_attrs) do
              {:ok, message} ->
                # Preload user data for broadcast
                message_with_user = CampfireBackend.Repo.preload(message, :user)
                
                # Broadcast to all users in this server
                broadcast(socket, "new_message", %{
                  id: message.id,
                  body: body,
                  username: user.username,
                  user_id: user.id,
                  channel_id: channel_id,
                  reply_to_id: reply_to_id,
                  user: message_with_user.user,
                  timestamp: DateTime.utc_now() |> DateTime.to_iso8601()
                })
                {:noreply, socket}
              {:error, _changeset} ->
                {:reply, {:error, %{reason: "failed_to_create_message"}}, socket}
            end
          else
            {:reply, {:error, %{reason: "write_access_denied"}}, socket}
          end
        else
          {:reply, {:error, %{reason: "channel_not_in_server"}}, socket}
        end
    end
  end

  @impl true
  def handle_in("get_messages", %{"channel_id" => channel_id}, socket) do
    user = socket.assigns[:user]
    server_id = socket.assigns[:server_id]
    
    # Verify channel belongs to this server
    case Chat.get_channel(channel_id) do
      nil ->
        {:reply, {:error, %{reason: "channel_not_found"}}, socket}
      channel ->
        if channel.server_id == server_id do
          # Check if user can access this channel
          if Chat.user_can_access_channel?(user, channel) do
            messages = Chat.get_channel_messages(channel_id)
            messages_with_users = CampfireBackend.Repo.preload(messages, :user)
            {:reply, {:ok, %{messages: messages_with_users}}, socket}
          else
            {:reply, {:error, %{reason: "channel_access_denied"}}, socket}
          end
        else
          {:reply, {:error, %{reason: "channel_not_in_server"}}, socket}
        end
    end
  end

  defp authorized?(user, server_id) do
    # Check if user exists and server_id is valid before querying
    user != nil && 
    server_id != nil && 
    server_id != "null" && 
    server_id != "" && 
    Chat.get_server(server_id) != nil
  end
end