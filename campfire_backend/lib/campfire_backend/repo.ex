defmodule CampfireBackend.Repo do
  use Ecto.Repo,
    otp_app: :campfire_backend,
    adapter: Ecto.Adapters.Postgres
end
