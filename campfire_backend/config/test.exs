import Config

# Configure your database
#
# The MIX_TEST_PARTITION environment variable can be used
# to provide built-in test partitioning in CI environment.
# Run `mix help test` for more information.
config :campfire_backend, CampfireBackend.Repo,
  username: "postgres",
  password: "postgres",
  hostname: "localhost",
  database: "campfire_backend_test#{System.get_env("MIX_TEST_PARTITION")}",
  pool: Ecto.Adapters.SQL.Sandbox,
  pool_size: System.schedulers_online() * 2

# We don't run a server during test. If one is required,
# you can enable the server option below.
config :campfire_backend, CampfireBackendWeb.Endpoint,
  http: [ip: {127, 0, 0, 1}, port: 4002],
  secret_key_base: "i5rSx11VGxYccF4pbQOEmzCyhy9F5T/HGYU9lDs3KL1wK0+iEOB1Bv9YKC+NLAIM",
  server: false

# In test we don't send emails
config :campfire_backend, CampfireBackend.Mailer, adapter: Swoosh.Adapters.Test

# Disable swoosh api client as it is only required for production adapters
config :swoosh, :api_client, false

# Print only warnings and errors during test
config :logger, level: :warning

# Initialize plugs at runtime for faster test compilation
config :phoenix, :plug_init_mode, :runtime
