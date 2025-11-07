defmodule CampfireBackend.Chat do
  @moduledoc """
  The Chat context.
  """

  import Ecto.Query, warn: false
  alias CampfireBackend.Repo

  alias CampfireBackend.Chat.{Server, Channel, Message, ServerMember, ServerInvite, DirectMessage, DirectMessageChannel, ChannelPermission}

  # Server functions
  def list_servers do
    Repo.all(Server)
  end

  def get_server!(id), do: Repo.get!(Server, id)
  def get_server(id), do: Repo.get(Server, id)

  def create_server(owner, attrs \\ %{}) do
    attrs = Map.put(attrs, "owner_id", owner.id)
    
    Repo.transaction(fn ->
      with {:ok, server} <- %Server{}
                           |> Server.changeset(attrs)
                           |> Repo.insert(),
           {:ok, _member} <- create_server_member(%{user_id: owner.id, server_id: server.id, role: "owner"}) do
        server
      else
        {:error, changeset} -> Repo.rollback(changeset)
      end
    end)
  end

  def update_server(%Server{} = server, attrs) do
    server
    |> Server.changeset(attrs)
    |> Repo.update()
  end

  def delete_server(%Server{} = server) do
    Repo.delete(server)
  end

  # Channel functions
  def list_channels_for_server(server_id) do
    from(c in Channel, where: c.server_id == ^server_id)
    |> Repo.all()
  end

  def get_channel!(id), do: Repo.get!(Channel, id)
  def get_channel(id), do: Repo.get(Channel, id)

  def create_channel(server, attrs \\ %{}) do
    attrs = Map.put(attrs, "server_id", server.id)
    
    %Channel{}
    |> Channel.changeset(attrs)
    |> Repo.insert()
  end

  def update_channel(%Channel{} = channel, attrs) do
    channel
    |> Channel.changeset(attrs)
    |> Repo.update()
  end

  def delete_channel(%Channel{} = channel) do
    Repo.delete(channel)
  end

  # Message functions
  def list_messages_for_channel(channel_id, limit \\ 50) do
    from(m in Message, 
      where: m.channel_id == ^channel_id,
      order_by: [desc: m.inserted_at],
      limit: ^limit,
      preload: [:user]
    )
    |> Repo.all()
    |> Enum.reverse()
  end

  def get_channel_messages(channel_id, limit \\ 50) do
    from(m in Message, 
      where: m.channel_id == ^channel_id,
      order_by: [asc: m.inserted_at],
      limit: ^limit,
      preload: [:user, :reply_to]
    )
    |> Repo.all()
  end

  def get_message!(id), do: Repo.get!(Message, id)

  def create_message(attrs \\ %{}) do
    %Message{}
    |> Message.changeset(attrs)
    |> Repo.insert()
  end

  def update_message(%Message{} = message, attrs) do
    message
    |> Message.changeset(attrs)
    |> Repo.update()
  end

  def delete_message(%Message{} = message) do
    Repo.delete(message)
  end

  # Server member functions
  def list_server_members(server_id) do
    from(sm in ServerMember, 
      where: sm.server_id == ^server_id,
      preload: [:user]
    )
    |> Repo.all()
  end

  def get_server_member(server_id, user_id) do
    Repo.get_by(ServerMember, user_id: user_id, server_id: server_id)
  end

  def create_server_member(attrs \\ %{}) do
    %ServerMember{}
    |> ServerMember.changeset(attrs)
    |> Repo.insert()
  end

  def delete_server_member(%ServerMember{} = server_member) do
    Repo.delete(server_member)
  end

  def user_servers(user_id) do
    from(s in Server,
      join: sm in ServerMember,
      on: s.id == sm.server_id,
      where: sm.user_id == ^user_id
    )
    |> Repo.all()
  end

  def list_servers_for_user(user) do
    user_servers(user.id)
  end

  def user_member_of_server?(user, server) do
    get_server_member(server.id, user.id) != nil
  end

  # Server invite functions
  def create_server_invite(server, user, attrs \\ %{}) do
    attrs = attrs
    |> Map.put("server_id", server.id)
    |> Map.put("created_by_id", user.id)
    
    %ServerInvite{}
    |> ServerInvite.changeset(attrs)
    |> Repo.insert()
  end

  def get_server_invite(code) do
    Repo.get_by(ServerInvite, code: code)
  end

  def get_server_invite_with_server(code) do
    from(i in ServerInvite, 
      where: i.code == ^code,
      preload: [:server]
    )
    |> Repo.one()
  end

  def list_server_invites(server_id) do
    from(i in ServerInvite, 
      where: i.server_id == ^server_id,
      preload: [:created_by]
    )
    |> Repo.all()
  end

  def use_server_invite(invite) do
    if invite_valid?(invite) do
      invite
      |> ServerInvite.changeset(%{uses: invite.uses + 1})
      |> Repo.update()
    else
      {:error, :invalid_invite}
    end
  end

  def delete_server_invite(invite) do
    Repo.delete(invite)
  end

  def join_server_by_invite(invite, user) do
    with {:ok, invite} <- use_server_invite(invite),
         {:ok, member} <- create_server_member(%{user_id: user.id, server_id: invite.server_id, role: "member"}) do
      {:ok, member}
    else
      {:error, :invalid_invite} -> {:error, :invalid_invite}
      {:error, changeset} -> {:error, changeset}
    end
  end

  defp invite_valid?(invite) do
    not_expired = is_nil(invite.expires_at) or NaiveDateTime.compare(invite.expires_at, NaiveDateTime.utc_now()) == :gt
    not_max_uses = invite.max_uses == 0 or invite.uses < invite.max_uses
    not_expired and not_max_uses
  end

  # Direct message functions
  def get_or_create_dm_channel(user1_id, user2_id) do
    # Ensure consistent ordering
    {user1_id, user2_id} = if user1_id < user2_id, do: {user1_id, user2_id}, else: {user2_id, user1_id}
    
    case Repo.get_by(DirectMessageChannel, user1_id: user1_id, user2_id: user2_id) do
      nil ->
        %DirectMessageChannel{}
        |> DirectMessageChannel.changeset(%{user1_id: user1_id, user2_id: user2_id})
        |> Repo.insert()
      dm_channel ->
        {:ok, dm_channel}
    end
  end

  def list_dm_channels_for_user(user_id) do
    dm_channels = from(dm in DirectMessageChannel,
      where: dm.user1_id == ^user_id or dm.user2_id == ^user_id,
      order_by: [desc: dm.last_message_at],
      preload: [:user1, :user2]
    )
    |> Repo.all()
    
    # Add unread counts to each channel
    dm_channels
    |> Enum.map(fn dm_channel ->
      unread_count = get_unread_dm_count(dm_channel.id, user_id)
      Map.put(dm_channel, :unread_count, unread_count)
    end)
  end

  def create_direct_message(attrs \\ %{}) do
    result = %DirectMessage{}
    |> DirectMessage.changeset(attrs)
    |> Repo.insert()
    
    case result do
      {:ok, dm} ->
        # Update last_message_at for the DM channel
        dm_channel = Repo.get!(DirectMessageChannel, dm.dm_channel_id)
        DirectMessageChannel.changeset(dm_channel, %{last_message_at: NaiveDateTime.utc_now()})
        |> Repo.update()
        
        {:ok, dm}
      error ->
        error
    end
  end

  def list_direct_messages(dm_channel_id, limit \\ 50) do
    from(dm in DirectMessage,
      where: dm.dm_channel_id == ^dm_channel_id,
      order_by: [asc: dm.inserted_at],
      limit: ^limit,
      preload: [:sender, :receiver, :reply_to]
    )
    |> Repo.all()
  end

  def mark_dm_as_read(dm_id, user_id) do
    dm = Repo.get!(DirectMessage, dm_id)
    if dm.receiver_id == user_id do
      dm
      |> DirectMessage.changeset(%{read_at: NaiveDateTime.utc_now()})
      |> Repo.update()
    else
      {:error, :unauthorized}
    end
  end

  def mark_dm_channel_as_read(dm_channel_id, user_id) do
    from(dm in DirectMessage,
      where: dm.dm_channel_id == ^dm_channel_id and dm.receiver_id == ^user_id and is_nil(dm.read_at)
    )
    |> Repo.update_all(set: [read_at: NaiveDateTime.utc_now()])
  end

  def get_unread_dm_count(dm_channel_id, user_id) do
    from(dm in DirectMessage,
      where: dm.dm_channel_id == ^dm_channel_id and dm.receiver_id == ^user_id and is_nil(dm.read_at)
    )
    |> Repo.aggregate(:count, :id)
  end

  # Channel permission functions
  def create_channel_permission(attrs \\ %{}) do
    %ChannelPermission{}
    |> ChannelPermission.changeset(attrs)
    |> Repo.insert()
  end

  def get_channel_permissions(channel_id) do
    from(cp in ChannelPermission, where: cp.channel_id == ^channel_id)
    |> Repo.all()
  end

  def user_can_access_channel?(user, channel) do
    # Get user's role in the server
    member = get_server_member(channel.server_id, user.id)
    
    if member == nil or member.banned_at != nil do
      false
    else
      # Check if channel requires a minimum role
      case channel.required_role do
        "owner" -> member.role == "owner"
        "admin" -> member.role in ["owner", "admin"]
        "member" -> member.role in ["owner", "admin", "member"]
        _ -> true
      end
    end
  end

  def user_can_write_to_channel?(user, channel) do
    unless user_can_access_channel?(user, channel) do
      false
    else
      # Check if user is muted
      member = get_server_member(channel.server_id, user.id)
      
      if member.muted_until && NaiveDateTime.compare(member.muted_until, NaiveDateTime.utc_now()) == :gt do
        false
      else
        # Check channel permissions
        case get_channel_permission(channel.id, member.role) do
          nil -> true  # Default allow
          permission -> permission.can_write
        end
      end
    end
  end

  def get_channel_permission(channel_id, role) do
    Repo.get_by(ChannelPermission, channel_id: channel_id, role: role)
  end

  # Enhanced server member functions
  def ban_server_member(server_member, banned_by_user, reason \\ nil) do
    server_member
    |> ServerMember.ban_changeset(%{
      banned_at: NaiveDateTime.utc_now(),
      banned_by_id: banned_by_user.id,
      banned_reason: reason
    })
    |> Repo.update()
  end

  def unban_server_member(server_member) do
    server_member
    |> ServerMember.unban_changeset(%{})
    |> Repo.update()
  end

  def update_server_member_role(server_member, new_role) do
    server_member
    |> ServerMember.changeset(%{role: new_role})
    |> Repo.update()
  end

  def mute_server_member(server_member, until_datetime) do
    server_member
    |> ServerMember.changeset(%{muted_until: until_datetime})
    |> Repo.update()
  end
end