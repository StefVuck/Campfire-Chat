defmodule CampfireBackend.Repo.Migrations.EnhanceServerMembersRoles do
  use Ecto.Migration

  def change do
    alter table(:server_members) do
      add :banned_at, :naive_datetime
      add :banned_by_id, references(:users, on_delete: :nilify_all, type: :binary_id)
      add :banned_reason, :text
      add :muted_until, :naive_datetime
    end
    
    create index(:server_members, [:banned_by_id])
  end
end