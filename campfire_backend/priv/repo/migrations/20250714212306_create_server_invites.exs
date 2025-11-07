defmodule CampfireBackend.Repo.Migrations.CreateServerInvites do
  use Ecto.Migration

  def change do
    create table(:server_invites, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :code, :string, null: false
      add :uses, :integer, default: 0
      add :max_uses, :integer, default: 0  # 0 means unlimited
      add :expires_at, :naive_datetime
      add :created_by_id, references(:users, on_delete: :delete_all, type: :binary_id), null: false
      add :server_id, references(:servers, on_delete: :delete_all, type: :binary_id), null: false

      timestamps()
    end

    create unique_index(:server_invites, [:code])
    create index(:server_invites, [:server_id])
    create index(:server_invites, [:created_by_id])
    create index(:server_invites, [:expires_at])
  end
end
