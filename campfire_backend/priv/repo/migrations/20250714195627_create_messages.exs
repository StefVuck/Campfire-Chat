defmodule CampfireBackend.Repo.Migrations.CreateMessages do
  use Ecto.Migration

  def change do
    create table(:messages, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :content, :text, null: false
      add :user_id, references(:users, on_delete: :delete_all, type: :binary_id)
      add :channel_id, references(:channels, on_delete: :delete_all, type: :binary_id)
      add :reply_to_id, references(:messages, on_delete: :nilify_all, type: :binary_id)

      timestamps()
    end

    create index(:messages, [:user_id])
    create index(:messages, [:channel_id])
    create index(:messages, [:reply_to_id])
    create index(:messages, [:inserted_at])
  end
end
