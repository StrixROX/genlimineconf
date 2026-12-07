#include "external/CLI11.hpp"

#include "cli.h"
#include "limine/update.h"

namespace {
void register_sub_update(CLI::App& app) {
  auto opts = std::make_shared<Limine::UpdateOpts>();

  auto* update = app.add_subcommand("update", "Update limine configuration");

  update->add_flag(
    "--dry-run",
    opts->dry_run,
    "Print limine configuration to `stdout` instead of writing to `limine.conf`"
  )->capture_default_str();

  update->callback([opts]() {
    Limine::update(*opts);
  });
}
}

namespace Cli {
int parse_args(int argc, const char *const *argv) {
  CLI::App app{ "Configuration manager for limine bootloader" };
  app.require_subcommand(1);

  register_sub_update(app);

  CLI11_PARSE(app, argc, argv);

  return 0;
}
}
