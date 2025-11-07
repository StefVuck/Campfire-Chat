defmodule CampfireBackend.Repo.Migrations.CreateServers do
  use Ecto.Migration

  def change do
    create table(:servers, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :name, :string, null: false
      add :description, :text
      add :icon_url, :string
      add :owner_id, references(:users, on_delete: :delete_all, type: :binary_id)

      timestamps()
    end

    create index(:servers, [:owner_id])
  end
end
