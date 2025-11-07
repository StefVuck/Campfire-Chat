defmodule CampfireBackend.Repo.Migrations.CreateDirectMessages do
  use Ecto.Migration

  def change do
    create table(:direct_message_channels, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :user1_id, references(:users, on_delete: :delete_all, type: :binary_id)
      add :user2_id, references(:users, on_delete: :delete_all, type: :binary_id)
      add :last_message_at, :naive_datetime
      
      timestamps()
    end
    
    create index(:direct_message_channels, [:user1_id])
    create index(:direct_message_channels, [:user2_id])
    create unique_index(:direct_message_channels, [:user1_id, :user2_id])
    
    create table(:direct_messages, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :content, :text, null: false
      add :sender_id, references(:users, on_delete: :delete_all, type: :binary_id)
      add :receiver_id, references(:users, on_delete: :delete_all, type: :binary_id)
      add :dm_channel_id, references(:direct_message_channels, on_delete: :delete_all, type: :binary_id)
      add :reply_to_id, references(:direct_messages, on_delete: :nilify_all, type: :binary_id)
      add :read_at, :naive_datetime
      
      timestamps()
    end
    
    create index(:direct_messages, [:sender_id])
    create index(:direct_messages, [:receiver_id])
    create index(:direct_messages, [:dm_channel_id])
    create index(:direct_messages, [:reply_to_id])
  end
end