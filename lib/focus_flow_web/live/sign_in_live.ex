defmodule FocusFlowWeb.SignInLive do
  use FocusFlowWeb, :live_view


  @impl true
  def mount(_params, _session, socket) do
    form = to_form(%{"email" => "", "password" => ""}, as: :user)
    {:ok,
     socket
     |> assign(:form, form)
     |> assign(:error, nil)
     |> assign(:loading, false)
     |> assign(:trigger_submit, false)
     |> assign(:current_scope, nil)}
  end

  @impl true
  def handle_event("validate", %{"user" => params}, socket) do
    form = to_form(params, as: :user)
    {:noreply, assign(socket, form: form)}
  end

  @impl true
  def handle_event("submit", %{"user" => params}, socket) do
    form = to_form(params, as: :user)
    {:noreply, socket |> assign(form: form, trigger_submit: true, loading: true)}
  end


end
