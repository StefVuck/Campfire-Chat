defmodule CampfireBackendWeb.RoomChannel do
  use CampfireBackendWeb, :channel

  alias CampfireBackend.Chat

  @impl true
  def join("room:" <> channel_name, payload, socket) do
    if authorized?(payload) do
      {:ok, assign(socket, :channel_name, channel_name)}
    else
      {:error, %{reason: "unauthorized"}}
    end
  end

  # Channels can be used in a request/response fashion
  # by sending replies to requests from the client
  @impl true
  def handle_in("ping", payload, socket) do
    {:reply, {:ok, payload}, socket}
  end

  # It is also common to receive messages from the client and
  # broadcast to everyone in the current topic (room:lobby).
  @impl true
  def handle_in("shout", payload, socket) do
    broadcast(socket, "shout", payload)
    {:noreply, socket}
  end

  # Handle new message events
  @impl true
  def handle_in("new_message", %{"body" => body}, socket) do
    user = socket.assigns[:user]
    username = if user, do: user.username, else: "Guest"
    
    broadcast(socket, "new_message", %{
      body: body,
      username: username,
      timestamp: DateTime.utc_now() |> DateTime.to_iso8601()
    })
    {:noreply, socket}
  end

  # Handle any other new_message format
  @impl true
  def handle_in("new_message", payload, socket) do
    body = payload["body"] || payload[:body] || "Unknown message"
    reply_to_id = payload["reply_to_id"]
    
    user = socket.assigns[:user]
    username = if user, do: user.username, else: "Guest"
    
    broadcast_data = %{
      id: "room_#{System.system_time(:millisecond)}",
      body: body,
      username: username,
      user_id: user && user.id,
      timestamp: DateTime.utc_now() |> DateTime.to_iso8601()
    }
    
    # Add reply information if available
    broadcast_data = if reply_to_id do
      broadcast_data
      |> Map.put(:reply_to_id, reply_to_id)
    else
      broadcast_data
    end
    
    broadcast(socket, "new_message", broadcast_data)
    {:noreply, socket}
  end

  # Add authorization logic here as required.
  defp authorized?(_payload) do
    true
  end
end