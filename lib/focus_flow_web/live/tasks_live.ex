defmodule FocusFlowWeb.TasksLive do
  use FocusFlowWeb, :live_view

  alias FocusFlow.Tasks.Task

  @impl true
  def mount(_params, session, socket) do
    socket =
      socket
      |> assign(:tasks, [])
      |> assign(:new_title, "")
      # Default to Medium
      |> assign(:new_priority, "2")
      |> assign(:new_lat, "")
      |> assign(:new_lng, "")
      |> assign(:editing_task_id, nil)
      |> assign(:edit_title, "")
      |> assign(:edit_priority, "2")

    current_user = socket.assigns[:current_user]
    IO.inspect(session, label: "TASKS_LIVE_SESSION")
    IO.inspect(socket.assigns, label: "TASKS_LIVE_ASSIGNS")

    # 🔐 Redirect if not logged in
    if is_nil(current_user) do
      {:ok, redirect(socket, to: "/sign-in")}
    else
      # 🔔 Subscribe to PubSub only when LiveView is connected
      if connected?(socket) do
        user_id = current_user.id

        FocusFlowWeb.Endpoint.subscribe("tasks:created:#{user_id}")
        FocusFlowWeb.Endpoint.subscribe("tasks:updated:#{user_id}")
        FocusFlowWeb.Endpoint.subscribe("tasks:destroyed:#{user_id}")
      end

      # 📥 Load user-specific tasks
      tasks = fetch_tasks(current_user)
      {:ok, assign(socket, :tasks, tasks)}
    end
  end

  @impl true
  def handle_params(params, _url, socket) do
    {:noreply, assign(socket, :filter, params["filter"] || "all")}
  end

  # 🔹 Fetch tasks using Ash with actor
  defp fetch_tasks(user) do
    case Ash.read(Task, actor: user) do
      {:ok, tasks} ->
        IO.inspect(length(tasks), label: "FETCHED_TASKS_COUNT")
        tasks

      {:error, error} ->
        IO.inspect(error, label: "FETCH_TASKS_ERROR")
        []
    end
  end

  @impl true
  def handle_event("filter", %{"filter" => filter}, socket) do
    {:noreply, assign(socket, :filter, filter)}
  end

  @impl true
  def handle_event("validate", params, socket) do
    {:noreply,
     socket
     |> assign(:new_title, params["title"] || "")
     |> assign(:new_priority, params["priority"] || "2")
     |> assign(:new_lat, params["lat"] || "")
     |> assign(:new_lng, params["lng"] || "")}
  end

  @impl true
  def handle_event("enter_pressed", _params, socket) do
    # ⌨️ Use the values already stored in memory since params might be empty
    params = %{
      "title" => socket.assigns.new_title,
      "priority" => socket.assigns.new_priority,
      "lat" => socket.assigns.new_lat,
      "lng" => socket.assigns.new_lng
    }

    handle_event("create_task", params, socket)
  end

  @impl true
  def handle_event("create_task", params, socket) do
    IO.puts("========================================")
    IO.puts("CREATE TASK SUBMISSION RECEIVED")

    user = socket.assigns.current_user

    # 📥 THE SOURCE OF TRUTH: The data sent in the form submission
    # Fallback to socket memory if params is empty (like from enter_pressed)
    title = params["title"] || socket.assigns.new_title
    priority = params["priority"] || socket.assigns.new_priority || "2"
    lat_val = (params["lat"] || socket.assigns.new_lat) |> to_string() |> String.trim()
    lng_val = (params["lng"] || socket.assigns.new_lng) |> to_string() |> String.trim()

    location =
      if lat_val != "" and lng_val != "" do
        case Float.parse(lat_val) do
          {lat, _} ->
            case Float.parse(lng_val) do
              {lng, _} -> %Geo.Point{coordinates: {lng, lat}, srid: 4326}
              _ -> nil
            end

          _ ->
            nil
        end
      else
        nil
      end

    attrs = %{
      title: title,
      priority: priority,
      location: location
    }

    IO.inspect(attrs, label: "FINAL_ASH_ATTRIBUTES")

    case Ash.create(Task, attrs, actor: user) do
      {:ok, task} ->
        IO.puts("✅ TASK CREATED SUCCESSFULLY: #{task.id}")

        {:noreply,
         socket
         |> assign(:new_title, "")
         |> assign(:new_lat, "")
         |> assign(:new_lng, "")
         # 🟢 Reset filter so user sees the new task
         |> assign(:filter, "all")
         |> assign(:tasks, fetch_tasks(user))
         |> put_flash(:info, "Task '#{task.title}' created!")}

      {:error, error} ->
        IO.puts("❌ ASH CREATE FAILED")
        err_obj = Ash.Error.to_error_class(error)
        IO.inspect(err_obj, label: "DETAILED_ERROR")
        {:noreply, put_flash(socket, :error, "Create failed: #{inspect(error)}")}
    end
  end

  # 🛠️ Emergency debug button
  @impl true
  def handle_event("debug_add", _params, socket) do
    IO.puts("🛠️ EMERGENCY DEBUG ADD TRIGGERED")
    user = socket.assigns.current_user
    attrs = %{title: "DEBUG_TASK_#{:rand.uniform(1000)}", priority: "2"}

    case Ash.create(Task, attrs, actor: user) do
      {:ok, task} ->
        {:noreply,
         socket
         |> assign(:tasks, fetch_tasks(user))
         |> assign(:filter, "all")
         |> put_flash(:info, "Debug Task '#{task.title}' added!")}

      {:error, error} ->
        IO.inspect(error, label: "DEBUG_ADD_ERROR")
        {:noreply, put_flash(socket, :error, "Debug Add failed")}
    end
  end

  @impl true
  def handle_event("toggle_complete", %{"id" => id}, socket) do
    user = socket.assigns.current_user
    task = Enum.find(socket.assigns.tasks, &(&1.id == id))

    if task do
      case Ash.update(task, %{completed: !task.completed}, actor: user) do
        {:ok, _} -> {:noreply, socket}
        {:error, _} -> {:noreply, put_flash(socket, :error, "Update failed")}
      end
    else
      {:noreply, socket}
    end
  end

  @impl true
  def handle_event("delete_task", %{"id" => id}, socket) do
    user = socket.assigns.current_user
    task = Enum.find(socket.assigns.tasks, &(&1.id == id))

    if task do
      case Ash.destroy(task, actor: user) do
        :ok -> {:noreply, socket}
        {:error, _} -> {:noreply, put_flash(socket, :error, "Delete failed")}
      end
    else
      {:noreply, socket}
    end
  end

  @impl true
  def handle_event("start_edit", %{"id" => id}, socket) do
    task = Enum.find(socket.assigns.tasks, &(&1.id == id))

    if task do
      {:noreply,
       socket
       |> assign(:editing_task_id, id)
       |> assign(:edit_title, task.title)
       |> assign(:edit_priority, task.priority)}
    else
      {:noreply, socket}
    end
  end

  @impl true
  def handle_event("cancel_edit", _params, socket) do
    {:noreply, assign(socket, :editing_task_id, nil)}
  end

  @impl true
  def handle_event("save_task", %{"title" => title, "priority" => priority}, socket) do
    user = socket.assigns.current_user
    id = socket.assigns.editing_task_id
    task = Enum.find(socket.assigns.tasks, &(&1.id == id))

    if task do
      case Ash.update(task, %{title: title, priority: priority}, actor: user) do
        {:ok, _} ->
          {:noreply, assign(socket, :editing_task_id, nil)}

        {:error, _} ->
          {:noreply, put_flash(socket, :error, "Update failed")}
      end
    else
      {:noreply, assign(socket, :editing_task_id, nil)}
    end
  end

  # 🔔 PubSub real-time updates
  @impl true
  def handle_info(%{event: event}, socket)
      when event in ["created", "updated", "destroyed"] do
    {:noreply, assign(socket, :tasks, fetch_tasks(socket.assigns.current_user))}
  end

  defp get_map_url(%Geo.Point{coordinates: {lng, lat}}) do
    "https://www.google.com/maps?q=#{lat},#{lng}"
  end

  defp get_map_url(_), do: "#"
end
