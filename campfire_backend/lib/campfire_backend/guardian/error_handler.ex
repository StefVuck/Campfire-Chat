defmodule CampfireBackend.Guardian.ErrorHandler do
  use CampfireBackendWeb, :controller

  def auth_error(conn, {type, _reason}, _opts) do
    conn
    |> put_status(:unauthorized)
    |> json(%{error: "Authentication required", type: type})
  end
end