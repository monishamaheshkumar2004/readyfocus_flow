defmodule FocusFlow.Types.Point do
  use Ash.Type

  @impl true
  def storage_type, do: :geometry

  @impl true
  def ecto_type, do: Geo.PostGIS.Geometry

  @impl true
  def cast_input(nil, _), do: {:ok, nil}

  @impl true
  def cast_input(value, _) do
    case value do
      %Geo.Point{} = point -> {:ok, point}
      %{"lat" => lat, "lng" => lng} -> cast_coords(lat, lng)
      %{lat: lat, lng: lng} -> cast_coords(lat, lng)
      _ -> :error
    end
  end

  defp cast_coords(lat, lng) do
    with {lat, _} <- Float.parse(to_string(lat)),
         {lng, _} <- Float.parse(to_string(lng)) do
      {:ok, %Geo.Point{coordinates: {lng, lat}, srid: 4326}}
    else
      _ -> :error
    end
  end

  @impl true
  def cast_stored(nil, _), do: {:ok, nil}

  @impl true
  def cast_stored(value, _) do
    case value do
      %Geo.Point{} = point -> {:ok, point}
      _ -> :error
    end
  end

  @impl true
  def dump_to_native(nil, _), do: {:ok, nil}

  @impl true
  def dump_to_native(value, _) do
    case value do
      %Geo.Point{} = point -> {:ok, point}
      _ -> :error
    end
  end
end
