if Code.ensure_loaded?(Igniter) do
  defmodule Mix.Tasks.ReactFlow.Install do
    @shortdoc "Installs LiveReact and React Flow in a Phoenix app"

    @moduledoc """
    Installs a LiveReact + React Flow starter setup in a Phoenix application.

    This task patches:

    - `mix.exs` (`live_react` dependency and assets aliases)
    - `config/dev.exs` and `config/prod.exs` (`:live_react` config + npm watcher)
    - `lib/<app>_web.ex` (`import LiveReact` in `html_helpers/0`)
    - `root.html.heex` (Vite assets wrapper)
    - `assets/` (Vite + React + React Flow starter files)
    - `router.ex` and `ReactFlowLive` example route/view
    """

    use Igniter.Mix.Task

    @impl Igniter.Mix.Task
    def info(_argv, _composing_task) do
      %Igniter.Mix.Task.Info{
        group: :react_flow,
        example: "mix react_flow.install"
      }
    end

    @impl Igniter.Mix.Task
    def igniter(igniter) do
      prefix = Igniter.Project.Module.module_name_prefix(igniter)
      web_module = :"#{prefix}Web"
      app_name = Igniter.Project.Application.app_name(igniter)
      router_module = Module.concat(web_module, Router)
      react_flow_live_module = Module.concat(web_module, ReactFlowLive)
      otp_app = prefix |> Module.split() |> List.last() |> Macro.underscore()

      igniter
      |> ensure_live_react_dep()
      |> ensure_assets_aliases()
      |> ensure_live_react_dev_config(app_name, web_module)
      |> ensure_live_react_prod_config()
      |> ensure_live_react_import(otp_app)
      |> ensure_layout_vite_wrapper(otp_app)
      |> create_asset_templates()
      |> ensure_package_json()
      |> ensure_vite_config()
      |> ensure_app_js()
      |> ensure_router_route(router_module)
      |> ensure_react_flow_live(react_flow_live_module, web_module)
      |> Igniter.add_notice("""
      React Flow installer completed.

      Next steps:

      1. Run Elixir dependencies:

           mix deps.get

      2. Install frontend dependencies:

           npm install --prefix assets

      3. Start your server and open:

           /react-flow
      """)
    end

    defp ensure_live_react_dep(igniter) do
      Igniter.Project.Deps.add_dep(igniter, {:live_react, "~> 1.1"},
        append?: true,
        on_exists: :skip
      )
    end

    defp ensure_assets_aliases(igniter) do
      igniter
      |> set_alias(
        "setup",
        ["deps.get", "assets.setup", "assets.build"],
        if_exists: :prepend
      )
      |> set_alias(
        "assets.setup",
        ["cmd --cd assets npm install"],
        if_exists: :replace
      )
      |> set_alias(
        "assets.build",
        ["cmd --cd assets npm run build", "cmd --cd assets npm run build-server"],
        if_exists: :replace
      )
      |> set_alias(
        "assets.deploy",
        ["cmd --cd assets npm run build", "cmd --cd assets npm run build-server", "phx.digest"],
        if_exists: :replace
      )
    end

    defp set_alias(igniter, alias_name, value, opts) do
      if_exists = Keyword.get(opts, :if_exists, :ignore)

      igniter =
        if if_exists == :replace do
          Igniter.Project.TaskAliases.modify_existing_alias(igniter, alias_name, fn zipper ->
            {:ok, Igniter.Code.Common.replace_code(zipper, value)}
          end)
        else
          igniter
        end

      if if_exists == :replace do
        Igniter.Project.TaskAliases.add_alias(igniter, alias_name, value, if_exists: :ignore)
      else
        Igniter.Project.TaskAliases.add_alias(igniter, alias_name, value, opts)
      end
    end

    defp ensure_live_react_dev_config(igniter, app_name, web_module) do
      endpoint = Module.concat(web_module, Endpoint)

      igniter
      |> Igniter.Project.Config.configure("dev.exs", app_name, [endpoint, :watchers], {
        :code,
        Sourceror.parse_string!(~S"""
        [npm: ["run", "dev", cd: Path.expand("../assets", __DIR__)]]
        """)
      })
      |> Igniter.Project.Config.configure(
        "dev.exs",
        :live_react,
        [:vite_host],
        "http://localhost:5173"
      )
      |> Igniter.Project.Config.configure("dev.exs", :live_react, [:ssr_module], {
        :code,
        Sourceror.parse_string!("LiveReact.SSR.ViteJS")
      })
      |> Igniter.Project.Config.configure("dev.exs", :live_react, [:ssr], false)
    end

    defp ensure_live_react_prod_config(igniter) do
      igniter
      |> Igniter.Project.Config.configure("prod.exs", :live_react, [:ssr_module], {
        :code,
        Sourceror.parse_string!("LiveReact.SSR.NodeJS")
      })
      |> Igniter.Project.Config.configure("prod.exs", :live_react, [:ssr], false)
    end

    defp ensure_live_react_import(igniter, otp_app) do
      web_file = "lib/#{otp_app}_web.ex"

      Igniter.update_file(igniter, web_file, fn source ->
        content = Rewrite.Source.get(source, :content)

        if String.contains?(content, "import LiveReact") do
          source
        else
          content =
            Regex.replace(
              ~r/(defp html_helpers do\s*\n\s*quote do\s*\n)/s,
              content,
              "\\1      import LiveReact\n",
              global: false
            )

          Rewrite.Source.update(source, :content, content)
        end
      end)
    end

    defp ensure_layout_vite_wrapper(igniter, otp_app) do
      root_layout = "lib/#{otp_app}_web/components/layouts/root.html.heex"

      Igniter.update_file(igniter, root_layout, fn source ->
        content = Rewrite.Source.get(source, :content)

        if String.contains?(content, "LiveReact.Reload.vite_assets") do
          source
        else
          replacement = """
            <LiveReact.Reload.vite_assets assets={["/js/app.js", "/css/app.css"]}>
              <link phx-track-static rel="stylesheet" href={~p"/assets/app.css"} />
              <script type="module" phx-track-static src={~p"/assets/app.js"}>
              </script>
            </LiveReact.Reload.vite_assets>
          """

          content =
            Regex.replace(
              ~r/<link[^>]*phx-track-static[^>]*href=\{~p"\/assets\/(?:css\/)?app\.css"\}[^>]*\/>\s*<script[^>]*phx-track-static[^>]*src=\{~p"\/assets\/(?:js\/)?app\.js"\}[^>]*>\s*<\/script>/s,
              content,
              replacement,
              global: false
            )

          Rewrite.Source.update(source, :content, content)
        end
      end)
    end

    defp create_asset_templates(igniter) do
      igniter
      |> create_from_template("assets/vite.config.js", "vite.config.js")
      |> create_from_template("assets/js/server.js", "js.server.js")
      |> create_from_template(
        "assets/react-components/nodes/AnnotationNode.jsx",
        "react_components.nodes.AnnotationNode.jsx"
      )
      |> create_from_template(
        "assets/react-components/nodes/ToolbarNode.jsx",
        "react_components.nodes.ToolbarNode.jsx"
      )
      |> create_from_template(
        "assets/react-components/nodes/ResizerNode.jsx",
        "react_components.nodes.ResizerNode.jsx"
      )
      |> create_from_template(
        "assets/react-components/nodes/CircleNode.jsx",
        "react_components.nodes.CircleNode.jsx"
      )
      |> create_from_template(
        "assets/react-components/nodes/TextInputNode.jsx",
        "react_components.nodes.TextInputNode.jsx"
      )
      |> create_from_template(
        "assets/react-components/edges/ButtonEdge.jsx",
        "react_components.edges.ButtonEdge.jsx"
      )
      |> create_from_template("assets/react-components/Graph.jsx", "react_components.Graph.jsx")
      |> create_from_template(
        "assets/react-components/initial-elements.jsx",
        "react_components.initial-elements.jsx"
      )
      |> create_from_template("assets/react-components/index.css", "react_components.index.css")
      |> create_from_template(
        "assets/react-components/xy-theme.css",
        "react_components.xy-theme.css"
      )
      |> create_from_template("assets/react-components/index.js", "react_components.index.js")
      |> create_from_template("assets/package.json", "package.json")
    end

    defp create_from_template(igniter, target_path, template_name) do
      content = template!(template_name)

      Igniter.create_new_file(igniter, target_path, content,
        on_exists: :overwrite,
        source_handler: Rewrite.Source,
        format?: false
      )
    end

    defp ensure_package_json(igniter) do
      Igniter.update_file(igniter, "assets/package.json", fn source ->
        content = Rewrite.Source.get(source, :content)

        content =
          content
          |> replace_script("\"build\": \"tsc && vite build\"", "\"build\": \"vite build\"")
          |> replace_script(
            "\"build-server\": \"tsc && vite build --ssr js/server.js --out-dir ../priv/react-components --minify esbuild && echo '{\\\"type\\\": \\\"module\\\" } ' > ../priv/react-components/package.json\"",
            "\"build-server\": \"vite build --ssr js/server.js --out-dir ../priv/react-components --minify esbuild && echo '{\\\"type\\\": \\\"module\\\" } ' > ../priv/react-components/package.json\""
          )
          |> ensure_json_entry("\"type\": \"module\"", "\"private\": true")
          |> ensure_json_dependency(
            "\"dependencies\": {",
            "\"@xyflow/react\": \"^12.10.0\""
          )
          |> ensure_json_dependency(
            "\"dependencies\": {",
            "\"live_react\": \"file:../deps/live_react\""
          )
          |> ensure_json_dependency(
            "\"dependencies\": {",
            "\"phoenix\": \"file:../deps/phoenix\""
          )
          |> ensure_json_dependency(
            "\"dependencies\": {",
            "\"phoenix_html\": \"file:../deps/phoenix_html\""
          )
          |> ensure_json_dependency(
            "\"dependencies\": {",
            "\"phoenix_live_view\": \"file:../deps/phoenix_live_view\""
          )
          |> ensure_json_dependency(
            "\"dependencies\": {",
            "\"react\": \"^19.1.0\""
          )
          |> ensure_json_dependency(
            "\"dependencies\": {",
            "\"react-dom\": \"^19.1.0\""
          )
          |> ensure_json_dependency(
            "\"dependencies\": {",
            "\"topbar\": \"^2.0.2\""
          )
          |> ensure_json_dependency(
            "\"devDependencies\": {",
            "\"@tailwindcss/vite\": \"^4.1.4\""
          )
          |> ensure_json_dependency(
            "\"devDependencies\": {",
            "\"@vitejs/plugin-react\": \"^4.3.1\""
          )
          |> ensure_json_dependency(
            "\"devDependencies\": {",
            "\"typescript\": \"^5.6.2\""
          )
          |> ensure_json_dependency(
            "\"devDependencies\": {",
            "\"vite\": \"^6.3.3\""
          )
          |> ensure_script("\"dev\": \"vite --host -l warn\"")
          |> ensure_script("\"build\": \"vite build\"")
          |> ensure_script(
            "\"build-server\": \"vite build --ssr js/server.js --out-dir ../priv/react-components --minify esbuild && echo '{\\\"type\\\": \\\"module\\\" } ' > ../priv/react-components/package.json\""
          )

        Rewrite.Source.update(source, :content, content)
      end)
    end

    defp replace_script(content, old_script, new_script) do
      if String.contains?(content, old_script) do
        String.replace(content, old_script, new_script, global: false)
      else
        content
      end
    end

    defp ensure_json_entry(content, entry, after_entry) do
      cond do
        String.contains?(content, entry) ->
          content

        String.contains?(content, after_entry) ->
          String.replace(content, after_entry, "#{after_entry},\n  #{entry}", global: false)

        true ->
          content
      end
    end

    defp ensure_json_dependency(content, block_header, dependency_line) do
      if String.contains?(content, dependency_line) do
        content
      else
        Regex.replace(
          ~r/(#{Regex.escape(block_header)}\s*\n)/,
          content,
          "\\1    #{dependency_line},\n",
          global: false
        )
      end
    end

    defp ensure_script(content, script_line) do
      if String.contains?(content, script_line) do
        content
      else
        Regex.replace(
          ~r/("scripts":\s*\{\s*\n)/,
          content,
          "\\1    #{script_line},\n",
          global: false
        )
      end
    end

    defp ensure_app_js(igniter) do
      Igniter.update_file(igniter, "assets/js/app.js", fn source ->
        content = Rewrite.Source.get(source, :content)

        content =
          content
          |> remove_colocated_hooks()
          |> normalize_topbar_import()
          |> ensure_import(~s(import { getHooks } from "live_react"), nil)
          |> ensure_import(~s(import components from "../react-components"), nil)
          |> ensure_hooks_merge()

        Rewrite.Source.update(source, :content, content)
      end)
    end

    defp ensure_vite_config(igniter) do
      Igniter.update_file(igniter, "assets/vite.config.js", fn source ->
        content = Rewrite.Source.get(source, :content)

        content =
          content
          |> ensure_vite_plugin_import()
          |> ensure_vite_plugin_usage()
          |> ensure_vite_ssr_setting()
          |> ensure_vite_commonjs_options()

        Rewrite.Source.update(source, :content, content)
      end)
    end

    defp ensure_vite_plugin_import(content) do
      cond do
        String.contains?(content, ~s(import liveReactPlugin from "live_react/vite-plugin")) ->
          content

        String.contains?(content, ~s(import { liveReact, phoenix } from "live_react/vite-plugin")) ->
          String.replace(
            content,
            ~s(import { liveReact, phoenix } from "live_react/vite-plugin"),
            ~s(import liveReactPlugin from "live_react/vite-plugin"),
            global: false
          )

        true ->
          ~s(import liveReactPlugin from "live_react/vite-plugin") <> "\n" <> content
      end
    end

    defp ensure_vite_plugin_usage(content) do
      content
      |> String.replace(
        "plugins: [react(), tailwindcss(), phoenix(), liveReact()]",
        "plugins: [react(), liveReactPlugin(), tailwindcss()]"
      )
      |> String.replace(
        "plugins: [react(), tailwindcss(), liveReact(), phoenix()]",
        "plugins: [react(), liveReactPlugin(), tailwindcss()]"
      )
      |> String.replace(
        "plugins: [react(), phoenix(), liveReact(), tailwindcss()]",
        "plugins: [react(), liveReactPlugin(), tailwindcss()]"
      )
      |> String.replace(
        "plugins: [react(), liveReact(), tailwindcss()]",
        "plugins: [react(), liveReactPlugin(), tailwindcss()]"
      )
      |> String.replace(
        "plugins: [react(), tailwindcss(), liveReact()]",
        "plugins: [react(), liveReactPlugin(), tailwindcss()]"
      )
      |> String.replace("const { liveReact, phoenix } = liveReactPlugin\n", "")
      |> String.replace("const { liveReact, phoenix } = liveReactPlugin\r\n", "")
    end

    defp ensure_vite_ssr_setting(content) do
      if String.contains?(content, "ssr:") do
        content
      else
        Regex.replace(
          ~r/(base:\s*mode\s*===\s*"production"\s*\?\s*"\/assets"\s*:\s*"",\n)/,
          content,
          "\\1  ssr: {\n    noExternal: mode === \"production\"\n  },\n",
          global: false
        )
      end
    end

    defp ensure_vite_commonjs_options(content) do
      if String.contains?(content, "commonjsOptions: { transformMixedEsModules: true }") do
        content
      else
        Regex.replace(
          ~r/(build:\s*\{\n)/,
          content,
          "\\1    commonjsOptions: { transformMixedEsModules: true },\n",
          global: false
        )
      end
    end

    defp remove_colocated_hooks(content) do
      content
      |> then(&Regex.replace(~r/^.*phoenix-colocated.*\n/m, &1, ""))
      |> then(&Regex.replace(~r/^\s*\/\/\s*\.\.\.colocatedHooks,?\s*\n/m, &1, ""))
      |> then(&Regex.replace(~r/^\s*\.\.\.colocatedHooks,?\s*\n/m, &1, ""))
      |> then(&Regex.replace(~r/\.\.\.colocatedHooks,?\s*/m, &1, ""))
    end

    defp normalize_topbar_import(content) do
      String.replace(
        content,
        ~s(import topbar from "../vendor/topbar"),
        ~s(import topbar from "topbar"),
        global: false
      )
    end

    defp ensure_import(content, expected, nil) do
      if String.contains?(content, expected) do
        content
      else
        expected <> "\n" <> content
      end
    end

    defp ensure_hooks_merge(content) do
      cond do
        String.contains?(content, "...getHooks(components)") or
            String.contains?(content, "...getHooks(components),") ->
          content

        Regex.match?(~r/let Hooks = \{\}/, content) ->
          String.replace(
            content,
            "let Hooks = {}",
            """
            let Hooks = {
              ...getHooks(components)
            }
            """,
            global: false
          )

        Regex.match?(~r/let Hooks = \{\s*([^}]*)\}/s, content) ->
          Regex.replace(
            ~r/let Hooks = \{\s*([^}]*)\}/s,
            content,
            fn _all, inside ->
              trimmed = String.trim(inside)

              if trimmed == "" do
                "let Hooks = {\n  ...getHooks(components)\n}"
              else
                "let Hooks = {\n  #{trimmed},\n  ...getHooks(components)\n}"
              end
            end,
            global: false
          )

        Regex.match?(~r/hooks:\s*\{[^}]*\}/s, content) ->
          Regex.replace(
            ~r/hooks:\s*\{([^}]*)\}/s,
            content,
            fn _all, inside ->
              trimmed = String.trim(inside)

              if trimmed == "" do
                "hooks: { ...getHooks(components) }"
              else
                "hooks: { #{trimmed}, ...getHooks(components) }"
              end
            end,
            global: false
          )

        true ->
          content
      end
    end

    defp ensure_router_route(igniter, router_module) do
      case Igniter.Project.Module.find_module(igniter, router_module) do
        {:ok, {igniter, source, _}} ->
          path = Rewrite.Source.get(source, :path)

          Igniter.update_file(igniter, path, fn source ->
            content = Rewrite.Source.get(source, :content)

            if String.contains?(content, ~s(live "/react-flow", ReactFlowLive)) do
              source
            else
              content =
                Regex.replace(
                  ~r/(scope "\/".*?do\s*\n\s*pipe_through :browser\s*\n)/s,
                  content,
                  "\\1\n    live \"/react-flow\", ReactFlowLive\n",
                  global: false
                )

              Rewrite.Source.update(source, :content, content)
            end
          end)

        {:error, igniter} ->
          Igniter.add_warning(
            igniter,
            "Could not find router module to add /react-flow route. Add `live \"/react-flow\", ReactFlowLive` manually."
          )
      end
    end

    defp ensure_react_flow_live(igniter, react_flow_live_module, web_module) do
      {exists?, igniter} = Igniter.Project.Module.module_exists(igniter, react_flow_live_module)

      if exists? do
        igniter
      else
        content = react_flow_live_content(web_module)
        Igniter.Project.Module.create_module(igniter, react_flow_live_module, content)
      end
    end

    defp react_flow_live_content(web_module) do
      """
      use #{inspect(web_module)}, :live_view

      @impl true
      def mount(_params, _session, socket) do
        socket =
          socket
          |> assign(:page_title, "React Flow")
          |> assign_new(:current_scope, fn -> nil end)

        {:ok, socket}
      end

      @impl true
      def render(assigns) do
        ~H\"\"\"
        <Layouts.app flash={@flash} current_scope={@current_scope}>
          <section class="mx-auto flex w-full max-w-7xl flex-col gap-4 px-4 py-6">
            <header class="space-y-1">
              <h1 class="text-2xl font-semibold tracking-tight text-zinc-900">React Flow Graph</h1>
              <p class="text-sm text-zinc-600">
                Example graph rendered via LiveReact and @xyflow/react.
              </p>
            </header>

            <div class="h-[70vh] w-full overflow-hidden rounded-xl border border-zinc-200 bg-white shadow-sm">
              <.react name="Graph" class="h-full w-full" />
            </div>
          </section>
        </Layouts.app>
        \"\"\"
      end
      """
    end

    defp template!(name) do
      rel_path = Path.join(["priv", "templates", "react_flow_installer", name])

      deps_path =
        case Mix.Project.deps_paths()[:react_flow] do
          nil -> nil
          dep_root -> Path.join(dep_root, rel_path)
        end

      app_dir_path = Application.app_dir(:react_flow, rel_path)
      source_path = Path.expand(Path.join(["..", "..", "..", rel_path]), __DIR__)

      [deps_path, app_dir_path, source_path]
      |> Enum.reject(&is_nil/1)
      |> Enum.find_value(fn path ->
        if File.exists?(path), do: File.read!(path), else: nil
      end)
      |> case do
        nil ->
          raise File.Error, reason: :enoent, action: "read file", path: app_dir_path

        content ->
          content
      end
    end
  end
end
