defmodule CampfireBackend.Repo.Migrations.EnhanceUsersForProfiles do
  use Ecto.Migration

  def change do
    alter table(:users) do
      add :description, :text
      add :emoji_avatar, :string
      add :display_name, :string
    end
  end
end