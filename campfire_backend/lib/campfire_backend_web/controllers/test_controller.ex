defmodule CampfireBackendWeb.TestController do
  use CampfireBackendWeb, :controller

  def simple(conn, _params) do
    conn
    |> put_resp_content_type("text/html")
    |> send_file(200, Path.join([:code.priv_dir(:campfire_backend), "static", "simple_test.html"]))
  end

  def debug(conn, _params) do
    conn
    |> put_resp_content_type("text/html")
    |> send_file(200, Path.join([:code.priv_dir(:campfire_backend), "static", "debug_test.html"]))
  end

  def test(conn, _params) do
    conn
    |> json(%{status: "ok", message: "API is working"})
  end
end