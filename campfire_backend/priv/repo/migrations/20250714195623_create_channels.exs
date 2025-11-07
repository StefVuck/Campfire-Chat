defmodule CampfireBackend.Repo.Migrations.CreateChannels do
  use Ecto.Migration

  def change do
    create table(:channels, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :name, :string, null: false
      add :description, :text
      add :channel_type, :string, default: "text"
      add :server_id, references(:servers, on_delete: :delete_all, type: :binary_id)

      timestamps()
    end

    create index(:channels, [:server_id])
  end
end
