defmodule CampfireBackend.Repo.Migrations.CreateServerMembers do
  use Ecto.Migration

  def change do
    create table(:server_members, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :user_id, references(:users, on_delete: :delete_all, type: :binary_id)
      add :server_id, references(:servers, on_delete: :delete_all, type: :binary_id)
      add :role, :string, default: "member"
      add :joined_at, :naive_datetime, default: fragment("now()"), null: false

      timestamps()
    end

    create unique_index(:server_members, [:user_id, :server_id])
    create index(:server_members, [:server_id])
    create index(:server_members, [:user_id])
  end
end
