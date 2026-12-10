#include <algorithm>
#include <memory>
#include <stdexcept>
#include <string>
#include <sys/ioctl.h>
#include <unistd.h>

#include "external/CLI11.hpp"

#include "cli.h"
#include "app.h"

namespace {

// Cli related
int query_term_width(int fallback = 100) {
  struct winsize w {};
  if (ioctl(STDOUT_FILENO, TIOCGWINSZ, &w) == 0 && w.ws_col > 0) {
    return static_cast<int>(w.ws_col);
  }
  return fallback;
}

void apply_terminal_width(CLI::App& app) {
  const int cols = query_term_width();
  auto fmt = app.get_formatter();
  const int left = std::min(30, std::max(16, cols / 3));
  const int right = std::max(24, cols - left - 4);
  const int para = std::max(40, cols - 4);

  fmt->column_width(static_cast<std::size_t>(left));
  fmt->right_column_width(static_cast<std::size_t>(right));
  fmt->description_paragraph_width(static_cast<std::size_t>(para));
  fmt->footer_paragraph_width(static_cast<std::size_t>(para));
}

class CleanFormatter : public CLI::Formatter {
 public:
  CleanFormatter() {
    enable_option_type_names(false);
  }

  std::string make_option_opts(const CLI::Option*) const override {
    return "";
  }
};

void configure_subcommand(CLI::App* sub) {
  sub->formatter(std::make_shared<CleanFormatter>());
  apply_terminal_width(*sub);
  sub->failure_message([](const CLI::App* target, const CLI::Error&) {
    return target ? target->help() : std::string{};
  });
}

bool is_valid_int(const std::string& s) {
  if (s.empty()) {
    return false;
  }
  try {
    (void)std::stoi(s);
    return true;
  } catch (const std::exception&) {
    return false;
  }
}

// Update limine.conf
void register_sub_update(CLI::App& app) {
  auto opts = std::make_shared<App::UpdateArgs>();

  auto* sub = app.add_subcommand("update", "Update limine configuration");
  configure_subcommand(sub);

  sub->add_flag(
    "--dry-run",
    opts->dry_run,
    "Print limine configuration to stdout instead of writing to limine.conf"
  );

  sub->callback([opts]() {
    App::update(*opts);
  });
}

// Directory related
void register_sub_add_dir(CLI::App& app) {
  auto opts = std::make_shared<App::AddDirArgs>();

  auto* sub = app.add_subcommand(
    "add-dir",
    "Add a new directory. If neither --parent-id nor --parent is passed, directory is added at root level"
  );
  configure_subcommand(sub);

  auto* kernel_opt = sub->add_flag(
    "-k,--kernel",
    opts->is_kernel_dir,
    "Mark directory as KERNEL_DIR. Lets you easily reference the directory in some commands"
  )->capture_default_str();

  auto* parent_id_opt = sub->add_option(
    "-P,--parent-id",
    opts->parent_id,
    "Parent directory ID under which to add the directory (cannot be used with --parent). If not found, directory is not added"
  )->type_name("ID");

  auto* parent_name_opt = sub->add_option(
    "-p,--parent",
    opts->parent_name,
    "Root-level parent directory name under which to add the directory (cannot be used with --parent-id). If not found, directory is not added"
  )->type_name("NAME");

  parent_id_opt->excludes(parent_name_opt);

  sub->add_option(
    "DIR_NAME",
    opts->name,
    "Name of the directory. Required unless --kernel is passed, in which case it defaults to NAME in /etc/os-release. Not created if a directory with the same name already exists in the target scope (parent or root)"
  );

  sub->parse_complete_callback([kernel_opt, opts]() {
    if (!*kernel_opt && opts->name.empty()) {
      throw CLI::ValidationError("DIR_NAME is required unless --kernel is passed");
    }
  });

  sub->callback([opts]() {
    App::add_dir(*opts);
  });
}

void register_sub_remove_dir(CLI::App& app) {
  auto opts = std::make_shared<App::RemoveDirArgs>();

  auto* sub = app.add_subcommand("remove-dir", "Remove a directory");
  configure_subcommand(sub);

  auto* parent_id_opt = sub->add_option(
    "-P,--parent-id",
    opts->parent_id,
    "Parent directory ID containing the directory to remove (cannot be used with --parent). If not found, directory is not removed"
  )->type_name("ID");

  auto* parent_name_opt = sub->add_option(
    "-p,--parent",
    opts->parent_name,
    "Root-level parent directory name containing the directory to remove (cannot be used with --parent-id). If not found, directory is not removed"
  )->type_name("NAME");

  parent_id_opt->excludes(parent_name_opt);

  sub->add_flag(
    "--id",
    opts->is_id,
    "Treat DIR as directory ID instead of a directory name"
  );

  sub->add_option(
    "DIR",
    opts->target,
    "Directory ID if --id is passed; otherwise directory name (at root level unless --parent-id or --parent is passed)"
  )->required();

  sub->parse_complete_callback([opts]() {
    if (opts->is_id && !is_valid_int(opts->target)) {
      throw CLI::ValidationError("ID must be an integer when --id is passed");
    }
  });

  sub->callback([opts]() {
    App::remove_dir(*opts);
  });
}

void register_sub_list_dir(CLI::App& app) {
  auto opts = std::make_shared<App::ListDirArgs>();

  auto* sub = app.add_subcommand("list-dir", "List directory contents");
  configure_subcommand(sub);

  auto* parent_id_opt = sub->add_option(
    "-P,--parent-id",
    opts->parent_id,
    "Parent directory ID containing the directory to list (cannot be used with --parent). If not found, contents are not listed"
  )->type_name("ID");

  auto* parent_name_opt = sub->add_option(
    "-p,--parent",
    opts->parent_name,
    "Root-level parent directory name containing the directory to list (cannot be used with --parent-id). If not found, contents are not listed"
  )->type_name("NAME");

  parent_id_opt->excludes(parent_name_opt);

  sub->add_flag(
    "--id",
    opts->is_id,
    "Treat DIR as directory ID instead of a directory name"
  );

  sub->add_option(
    "DIR",
    opts->target,
    "Directory ID if --id is passed; otherwise directory name (at root level unless --parent-id or --parent is passed)"
  )->required();

  sub->parse_complete_callback([opts]() {
    if (opts->is_id && !is_valid_int(opts->target)) {
      throw CLI::ValidationError("ID must be an integer when --id is passed");
    }
  });

  sub->callback([opts]() {
    App::list_dir(*opts);
  });
}

void register_sub_rename_dir(CLI::App& app) {
  auto opts = std::make_shared<App::RenameDirArgs>();

  auto* sub = app.add_subcommand("rename-dir", "Rename a directory");
  configure_subcommand(sub);

  auto* parent_id_opt = sub->add_option(
    "-P,--parent-id",
    opts->parent_id,
    "Parent directory ID containing the directory to rename (cannot be used with --parent). If not found, directory is not renamed"
  )->type_name("ID");

  auto* parent_name_opt = sub->add_option(
    "-p,--parent",
    opts->parent_name,
    "Root-level parent directory name containing the directory to rename (cannot be used with --parent-id). If not found, directory is not renamed"
  )->type_name("NAME");

  parent_id_opt->excludes(parent_name_opt);

  sub->add_flag(
    "--id",
    opts->is_id,
    "Treat DIR as directory ID instead of a directory name"
  );

  sub->add_option(
    "DIR",
    opts->target,
    "Directory ID if --id is passed; otherwise directory name (at root level unless --parent-id or --parent is passed)"
  )->required();

  sub->add_option(
    "NEW_NAME",
    opts->new_name,
    "New name for the directory"
  )->required();

  sub->parse_complete_callback([opts]() {
    if (opts->is_id && !is_valid_int(opts->target)) {
      throw CLI::ValidationError("ID must be an integer when --id is passed");
    }
  });

  sub->callback([opts]() {
    App::rename_dir(*opts);
  });
}

// Entry related
void register_sub_add_entry(CLI::App& app) {
  auto opts = std::make_shared<App::AddEntryArgs>();

  auto* sub = app.add_subcommand(
    "add-entry",
    "Add an entry. If neither --kernel, nor --parent-id, nor --parent is passed, entry is added at root level"
  );
  configure_subcommand(sub);

  auto* kernel_opt = sub->add_flag(
    "-k,--kernel",
    opts->is_kernel_dir,
    "Add entry to the directory marked as KERNEL_DIR (cannot be used with --parent-id or --parent). If not found, entry is not added"
  )->capture_default_str();

  auto* parent_id_opt = sub->add_option(
    "-P,--parent-id",
    opts->parent_id,
    "Parent directory ID under which to add the entry (cannot be used with --kernel or --parent). If not found, entry is not added"
  )->type_name("ID");

  auto* parent_name_opt = sub->add_option(
    "-p,--parent",
    opts->parent_name,
    "Root-level parent directory name under which to add the entry (cannot be used with --kernel or --parent-id). If not found, entry is not added"
  )->type_name("NAME");

  sub->add_option(
    "--t_updated",
    opts->t_updated,
    "Unix epoch timestamp when the hook was invoked. If passed, overwrites or adds only if the entry was last modified with a timestamp less than TIME"
  )->type_name("TIME");

  sub->add_option(
    "ENTRY_NAME",
    opts->name,
    "Name of the entry to add"
  )->required();

  sub->add_option(
    "ENTRY_DATA",
    opts->data,
    "Newline-separated 'key: value' entry options as per Limine CONFIG.md (https://github.com/limine-bootloader/limine/blob/v12.x/CONFIG.md). Not validated by genlimineconf; must follow Limine locally assignable options rules"
  )->required();

  parent_id_opt->excludes(parent_name_opt);
  parent_id_opt->excludes(kernel_opt);
  parent_name_opt->excludes(kernel_opt);

  sub->callback([opts]() {
    App::add_entry(*opts);
  });
}

void register_sub_remove_entry(CLI::App& app) {
  auto opts = std::make_shared<App::RemoveEntryArgs>();

  auto* sub = app.add_subcommand(
    "remove-entry",
    "Remove an entry. If neither --kernel, nor --parent-id, nor --parent is passed, entry is removed from root level"
  );
  configure_subcommand(sub);

  auto* kernel_opt = sub->add_flag(
    "-k,--kernel",
    opts->is_kernel_dir,
    "Remove entry from the directory marked as KERNEL_DIR (cannot be used with --parent-id or --parent). If not found, entry is not removed"
  )->capture_default_str();

  auto* parent_id_opt = sub->add_option(
    "-P,--parent-id",
    opts->parent_id,
    "Parent directory ID containing the entry to remove (cannot be used with --kernel or --parent). If not found, entry is not removed"
  )->type_name("ID");

  auto* parent_name_opt = sub->add_option(
    "-p,--parent",
    opts->parent_name,
    "Root-level parent directory name containing the entry to remove (cannot be used with --kernel or --parent-id). If not found, entry is not removed"
  )->type_name("NAME");

  sub->add_option(
    "--t_updated",
    opts->t_updated,
    "Unix epoch timestamp when the hook was invoked. If passed, removes only if the entry was last modified with a timestamp less than TIME"
  )->type_name("TIME");

  sub->add_flag(
    "--id",
    opts->is_id,
    "Treat ENTRY as entry ID instead of an entry name"
  );

  sub->add_option(
    "ENTRY",
    opts->target,
    "Entry ID if --id is passed; otherwise entry name (at root level unless --kernel, --parent-id, or --parent is passed)"
  )->required();

  parent_id_opt->excludes(parent_name_opt);
  parent_id_opt->excludes(kernel_opt);
  parent_name_opt->excludes(kernel_opt);

  sub->parse_complete_callback([opts]() {
    if (opts->is_id && !is_valid_int(opts->target)) {
      throw CLI::ValidationError("ID must be an integer when --id is passed");
    }
  });

  sub->callback([opts]() {
    App::remove_entry(*opts);
  });
}

void register_sub_show_entry(CLI::App& app) {
  auto opts = std::make_shared<App::ShowEntryArgs>();

  auto* sub = app.add_subcommand("show-entry", "Show entry info and content");
  configure_subcommand(sub);

  auto* kernel_opt = sub->add_flag(
    "-k,--kernel",
    opts->is_kernel_dir,
    "List entry details from the directory marked as KERNEL_DIR (cannot be used with --parent-id or --parent)"
  )->capture_default_str();

  auto* parent_id_opt = sub->add_option(
    "-P,--parent-id",
    opts->parent_id,
    "Parent directory ID containing the entry (cannot be used with --kernel or --parent)"
  )->type_name("ID");

  auto* parent_name_opt = sub->add_option(
    "-p,--parent",
    opts->parent_name,
    "Root-level parent directory name containing the entry (cannot be used with --kernel or --parent-id)"
  )->type_name("NAME");

  sub->add_flag(
    "--id",
    opts->is_id,
    "Treat ENTRY as entry ID instead of an entry name"
  );

  sub->add_option(
    "ENTRY",
    opts->target,
    "Entry ID if --id is passed; otherwise entry name (at root level unless --kernel, --parent-id, or --parent is passed)"
  )->required();

  parent_id_opt->excludes(parent_name_opt);
  parent_id_opt->excludes(kernel_opt);
  parent_name_opt->excludes(kernel_opt);

  sub->parse_complete_callback([opts]() {
    if (opts->is_id && !is_valid_int(opts->target)) {
      throw CLI::ValidationError("ID must be an integer when --id is passed");
    }
  });

  sub->callback([opts]() {
    App::show_entry(*opts);
  });
}

void register_sub_rename_entry(CLI::App& app) {
  auto opts = std::make_shared<App::RenameEntryArgs>();

  auto* sub = app.add_subcommand("rename-entry", "Rename an entry");
  configure_subcommand(sub);

  auto* kernel_opt = sub->add_flag(
    "-k,--kernel",
    opts->is_kernel_dir,
    "Look up entry inside the directory marked as KERNEL_DIR (cannot be used with --parent-id or --parent)"
  )->capture_default_str();

  auto* parent_id_opt = sub->add_option(
    "-P,--parent-id",
    opts->parent_id,
    "Parent directory ID containing the entry to rename (cannot be used with --parent). If not found, entry is not renamed"
  )->type_name("ID");

  auto* parent_name_opt = sub->add_option(
    "-p,--parent",
    opts->parent_name,
    "Root-level parent directory name containing the entry to rename (cannot be used with --kernel or --parent-id). If not found, entry is not renamed"
  )->type_name("NAME");

  sub->add_option(
    "--t_updated",
    opts->t_updated,
    "Unix epoch timestamp when the hook was invoked. If passed, renames only if the entry was last modified with a timestamp less than TIME"
  )->type_name("TIME");

  sub->add_flag(
    "--id",
    opts->is_id,
    "Treat ENTRY as entry ID instead of an entry name"
  );

  sub->add_option(
    "ENTRY",
    opts->target,
    "Entry ID if --id is passed; otherwise entry name (at root level unless --kernel, --parent-id, or --parent is passed)"
  )->required();

  sub->add_option(
    "NEW_NAME",
    opts->new_name,
    "New name for the entry"
  )->required();

  parent_id_opt->excludes(parent_name_opt);
  parent_id_opt->excludes(kernel_opt);
  parent_name_opt->excludes(kernel_opt);

  sub->parse_complete_callback([opts]() {
    if (opts->is_id && !is_valid_int(opts->target)) {
      throw CLI::ValidationError("ID must be an integer when --id is passed");
    }
  });

  sub->callback([opts]() {
    App::rename_entry(*opts);
  });
}

// Option related
void register_sub_show_options(CLI::App& app) {
  auto* sub = app.add_subcommand(
    "show-options",
    "List global Limine options defined in /etc/genlimineconf/global_options.conf"
  );
  configure_subcommand(sub);

  sub->callback([]() {
    App::show_options();
  });
}

} // namespace

namespace Cli {

int parse_args(int argc, const char *const *argv) {
  CLI::App app{ "Configuration manager for limine bootloader" };
  app.require_subcommand(1);
  apply_terminal_width(app);
  app.failure_message([](const CLI::App* target, const CLI::Error&) {
    return target ? target->help() : std::string{};
  });

  register_sub_update(app);

  register_sub_add_dir(app);
  register_sub_remove_dir(app);
  register_sub_list_dir(app);
  register_sub_rename_dir(app);

  register_sub_add_entry(app);
  register_sub_remove_entry(app);
  register_sub_show_entry(app);
  register_sub_rename_entry(app);

  register_sub_show_options(app);

  CLI11_PARSE(app, argc, argv);

  return 0;
}

} // namespace Cli
