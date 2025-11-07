defmodule CampfireBackend.Repo.Migrations.AddChannelPermissions do
  use Ecto.Migration

  def change do
    alter table(:channels) do
      add :required_role, :string, default: "member"
      add :is_private, :boolean, default: false
    end
    
    create table(:channel_permissions, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :channel_id, references(:channels, on_delete: :delete_all, type: :binary_id)
      add :role, :string, null: false
      add :can_read, :boolean, default: true
      add :can_write, :boolean, default: true
      add :can_manage, :boolean, default: false
      
      timestamps()
    end
    
    create index(:channel_permissions, [:channel_id])
    create unique_index(:channel_permissions, [:channel_id, :role])
  end
end