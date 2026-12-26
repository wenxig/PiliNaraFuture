#include "my_application.h"

#include <flutter_linux/flutter_linux.h>
#include <webkit2/webkit2.h>
#ifdef GDK_WINDOWING_X11
#include <gdk/gdkx.h>
#endif

#include "flutter/generated_plugin_registrant.h"

void RegisterLinuxContextMenu(FlView* view);

struct _MyApplication {
  GtkApplication parent_instance;
  char **dart_entrypoint_arguments;
};

G_DEFINE_TYPE(MyApplication, my_application, GTK_TYPE_APPLICATION)

// Called when first Flutter frame received.
static void first_frame_cb(MyApplication *self, FlView *view) {
  gtk_widget_show(gtk_widget_get_toplevel(GTK_WIDGET(view)));
}

// Read manual GNOME settings when available. Other desktops can supply
// http_proxy, https_proxy and no_proxy through the process environment.
static void read_network_proxy(FlMethodChannel*, FlMethodCall* call, gpointer) {
  if (g_str_equal(fl_method_call_get_name(call), "webView")) {
    auto* args = fl_method_call_get_args(call);
    auto* url = fl_value_lookup_string(args, "url");
    auto* manager = webkit_web_context_get_website_data_manager(
        webkit_web_context_get_default());
    if (url) {
      auto* rules = fl_value_lookup_string(args, "bypass");
      g_auto(GStrv) bypass = g_new0(gchar*, fl_value_get_length(rules) + 1);
      for (size_t i = 0; i < fl_value_get_length(rules); ++i) {
        bypass[i] = g_strdup(fl_value_get_string(fl_value_get_list_value(rules, i)));
      }
      auto* proxy = webkit_network_proxy_settings_new(fl_value_get_string(url),
          const_cast<const gchar**>(bypass));
      webkit_website_data_manager_set_network_proxy_settings(
          manager, WEBKIT_NETWORK_PROXY_MODE_CUSTOM, proxy);
      webkit_network_proxy_settings_free(proxy);
    } else {
      auto mode = fl_value_get_bool(fl_value_lookup_string(args, "system"))
          ? WEBKIT_NETWORK_PROXY_MODE_DEFAULT : WEBKIT_NETWORK_PROXY_MODE_NO_PROXY;
      webkit_website_data_manager_set_network_proxy_settings(manager, mode, nullptr);
    }
    fl_method_call_respond_success(call, nullptr, nullptr);
    return;
  }
  g_autoptr(FlValue) values = fl_value_new_map();
  auto* source = g_settings_schema_source_get_default();
  g_autoptr(GSettingsSchema) schema = source ? g_settings_schema_source_lookup(
      source, "org.gnome.system.proxy", TRUE) : nullptr;
  if (schema) {
    g_autoptr(GSettings) settings = g_settings_new_full(schema, nullptr, nullptr);
    g_autofree gchar* mode = g_settings_get_string(settings, "mode");
    if (g_str_equal(mode, "manual")) {
      const char* schemes[] = {"http", "https"};
      for (auto scheme : schemes) {
        g_autoptr(GSettings) child = g_settings_get_child(settings, scheme);
        g_autofree gchar* host = g_settings_get_string(child, "host");
        gint port = g_settings_get_int(child, "port");
        if (*host && port > 0) {
          g_autofree gchar* address = g_strdup_printf(
              g_hostname_is_ip_address(host) && g_strrstr(host, ":")
                  ? "[%s]:%d" : "%s:%d", host, port);
          fl_value_set_string_take(values, scheme, fl_value_new_string(address));
        }
      }
      g_auto(GStrv) ignored = g_settings_get_strv(settings, "ignore-hosts");
      g_autofree gchar* bypass = g_strjoinv(",", ignored);
      fl_value_set_string_take(values, "bypass", fl_value_new_string(bypass));
    }
  }
  fl_method_call_respond_success(call, values, nullptr);
}

// Implements GApplication::activate.
static void my_application_activate(GApplication *application) {
  MyApplication *self = MY_APPLICATION(application);

  // A repeated launch is forwarded to this unique application instance.
  GList *windows = gtk_application_get_windows(GTK_APPLICATION(application));
  if (windows != nullptr) {
    GtkWindow *window = GTK_WINDOW(windows->data);
    gtk_widget_show(GTK_WIDGET(window));
    gtk_window_present(window);
    return;
  }

  GtkWindow *window =
      GTK_WINDOW(gtk_application_window_new(GTK_APPLICATION(application)));

  // Use a header bar when running in GNOME as this is the common style used
  // by applications and is the setup most users will be using (e.g. Ubuntu
  // desktop).
  // If running on X and not using GNOME then just use a traditional title bar
  // in case the window manager does more exotic layout, e.g. tiling.
  // If running on Wayland assume the header bar will work (may need changing
  // if future cases occur).

  const gboolean use_header_bar = [window]() -> gboolean {
    if (g_file_test(g_build_filename(g_get_user_data_dir(),
                                     "io.github.wenxig.pilinarafuture", "use_ssd", NULL),
                    G_FILE_TEST_EXISTS))
      return FALSE;

#ifdef GDK_WINDOWING_X11
    GdkScreen *screen = gtk_window_get_screen(window);
    if (GDK_IS_X11_SCREEN(screen)) {
      const gchar *wm_name = gdk_x11_screen_get_window_manager_name(screen);
      if (g_strcmp0(wm_name, "GNOME Shell") != 0) {
        return FALSE;
      }
    }
#endif
    return TRUE;
  }();

  if (use_header_bar) {
    GtkHeaderBar *header_bar = GTK_HEADER_BAR(gtk_header_bar_new());
    gtk_widget_show(GTK_WIDGET(header_bar));
    gtk_header_bar_set_title(header_bar, "PiliNaraFuture");
    gtk_header_bar_set_show_close_button(header_bar, TRUE);
    gtk_window_set_titlebar(window, GTK_WIDGET(header_bar));
  } else {
    gtk_window_set_title(window, "PiliNaraFuture");
  }

  gtk_window_set_default_size(window, 1280, 720);

  g_autoptr(FlDartProject) project = fl_dart_project_new();
  fl_dart_project_set_enable_impeller(project, FALSE);// Disable Impeller on Linux due to current stability issues.

  fl_dart_project_set_dart_entrypoint_arguments(
      project, self->dart_entrypoint_arguments);

  FlView *view = fl_view_new(project);
  GdkRGBA background_color;
  // Background defaults to black, override it here if necessary, e.g. #00000000
  // for transparent.
  gdk_rgba_parse(&background_color, "#000000");
  fl_view_set_background_color(view, &background_color);
  gtk_widget_show(GTK_WIDGET(view));

  gtk_container_add(GTK_CONTAINER(window), GTK_WIDGET(view));

  // Show the window when Flutter renders.
  // Requires the view to be realized so we can start rendering.
  g_signal_connect_swapped(view, "first-frame", G_CALLBACK(first_frame_cb),
                           self);
  gtk_widget_realize(GTK_WIDGET(view));

  fl_register_plugins(FL_PLUGIN_REGISTRY(view));
  RegisterLinuxContextMenu(view);
  g_autoptr(FlStandardMethodCodec) codec = fl_standard_method_codec_new();
  g_autoptr(FlMethodChannel) proxy_channel = fl_method_channel_new(
      fl_engine_get_binary_messenger(fl_view_get_engine(view)),
      "PiliNaraFuture/networkProxy", FL_METHOD_CODEC(codec));
  fl_method_channel_set_method_call_handler(
      proxy_channel, read_network_proxy, nullptr, nullptr);

  gtk_widget_grab_focus(GTK_WIDGET(view));
}

// Implements GApplication::local_command_line.
static gboolean my_application_local_command_line(GApplication *application,
                                                  gchar ***arguments,
                                                  int *exit_status) {
  MyApplication *self = MY_APPLICATION(application);
  // Strip out the first argument as it is the binary name.
  self->dart_entrypoint_arguments = g_strdupv(*arguments + 1);

  g_autoptr(GError) error = nullptr;
  if (!g_application_register(application, nullptr, &error)) {
    g_warning("Failed to register: %s", error->message);
    *exit_status = 1;
    return TRUE;
  }

  g_application_activate(application);
  *exit_status = 0;

  return FALSE;
}

// Implements GApplication::startup.
static void my_application_startup(GApplication *application) {
  // MyApplication* self = MY_APPLICATION(object);

  // Perform any actions required at application startup.

  G_APPLICATION_CLASS(my_application_parent_class)->startup(application);
}

// Implements GApplication::shutdown.
static void my_application_shutdown(GApplication *application) {
  // MyApplication* self = MY_APPLICATION(object);

  // Perform any actions required at application shutdown.

  G_APPLICATION_CLASS(my_application_parent_class)->shutdown(application);
}

// Implements GObject::dispose.
static void my_application_dispose(GObject *object) {
  MyApplication *self = MY_APPLICATION(object);
  g_clear_pointer(&self->dart_entrypoint_arguments, g_strfreev);
  G_OBJECT_CLASS(my_application_parent_class)->dispose(object);
}

static void my_application_class_init(MyApplicationClass *klass) {
  G_APPLICATION_CLASS(klass)->activate = my_application_activate;
  G_APPLICATION_CLASS(klass)->local_command_line =
      my_application_local_command_line;
  G_APPLICATION_CLASS(klass)->startup = my_application_startup;
  G_APPLICATION_CLASS(klass)->shutdown = my_application_shutdown;
  G_OBJECT_CLASS(klass)->dispose = my_application_dispose;
}

static void my_application_init(MyApplication *self) {}

MyApplication *my_application_new() {
  // Set the program name to the application ID, which helps various systems
  // like GTK and desktop environments map this running application to its
  // corresponding .desktop file. This ensures better integration by allowing
  // the application to be recognized beyond its binary name.
  g_set_prgname(APPLICATION_ID);

  return MY_APPLICATION(g_object_new(
      my_application_get_type(), "application-id", APPLICATION_ID, "flags",
      static_cast<GApplicationFlags>(G_APPLICATION_HANDLES_COMMAND_LINE |
                                     G_APPLICATION_HANDLES_OPEN),
      nullptr));
}
