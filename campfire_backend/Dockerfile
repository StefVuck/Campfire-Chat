# Use the official Elixir image with Erlang/OTP
FROM elixir:1.15-alpine

# Install build dependencies
RUN apk add --no-cache build-base git curl postgresql-client inotify-tools

# Set environment variables
ENV MIX_ENV=dev

# Create app directory
WORKDIR /app

# Install hex and rebar
RUN mix local.hex --force && \
    mix local.rebar --force

# Copy mix files and get dependencies
COPY mix.exs mix.lock ./
RUN mix deps.get

# Copy source code
COPY . .

# Compile the project
RUN mix compile

# Expose port
EXPOSE 4000

# Start the Phoenix server
CMD ["mix", "phx.server"]