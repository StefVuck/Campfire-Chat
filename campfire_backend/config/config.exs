# This file is responsible for configuring your application
# and its dependencies with the aid of the Config module.
#
# This configuration file is loaded before any dependency and
# is restricted to this project.

# General application configuration
import Config

config :campfire_backend,
  ecto_repos: [CampfireBackend.Repo],
  generators: [timestamp_type: :utc_datetime]

# Configures the endpoint
config :campfire_backend, CampfireBackendWeb.Endpoint,
  url: [host: "localhost"],
  adapter: Bandit.PhoenixAdapter,
  render_errors: [
    formats: [json: CampfireBackendWeb.ErrorJSON],
    layout: false
  ],
  pubsub_server: CampfireBackend.PubSub,
  live_view: [signing_salt: "NeXuWcVX"]

# Configures the mailer
#
# By default it uses the "Local" adapter which stores the emails
# locally. You can see the emails in your browser, at "/dev/mailbox".
#
# For production it's recommended to configure a different adapter
# at the `config/runtime.exs`.
config :campfire_backend, CampfireBackend.Mailer, adapter: Swoosh.Adapters.Local

# Configures Elixir's Logger
config :logger, :console,
  format: "$time $metadata[$level] $message\n",
  metadata: [:request_id]

# Use Jason for JSON parsing in Phoenix
config :phoenix, :json_library, Jason

# Configure Guardian
config :campfire_backend, CampfireBackend.Guardian,
  issuer: "campfire_backend",
  secret_key: System.get_env("GUARDIAN_SECRET_KEY") || "your-secret-key-here"

# Import environment specific config. This must remain at the bottom
# of this file so it overrides the configuration defined above.
import_config "#{config_env()}.exs"
