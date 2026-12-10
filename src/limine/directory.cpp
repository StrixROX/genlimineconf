#include <cstdint>
#include <filesystem>
#include <format>
#include <fstream>
#include <string>

#include "config.h"
#include "fs/state.h"
#include "directory.h"

namespace Directory {
void add(
  const std::int64_t& t_invoked,
  const std::string& name,
  int parent_id
) {
  const std::filesystem::path limine_conf_filepath = Filesystem::get_limine_conf_filepath();
  const std::filesystem::path state_filepath{ Config::STATEFILE };

  Filesystem::get_lock(state_filepath);

  try {
    Filesystem::State::add_dir(t_invoked, name, parent_id);
  }
  catch (const Filesystem::State::RaceError& e) {
    return;
  }

  Filesystem::get_lock(limine_conf_filepath);
  Filesystem::LimineConf::save();
}

void list(
  const std::int64_t t_invoked,
  int id
);
void list(
  const std::int64_t t_invoked,
  const std::string& name, // assumes parent_id = -1
);

void rename(
  const std::int64_t t_invoked,
  const std::string& old_name, // assumes parent_id = -1
  const std::string& new_name
)
void rename(
  const std::int64_t t_invoked,
  int id,
  const std::string& new_name
);

void remove(
  const std::int64_t t_invoked,
  const std::string& name, // assumes parent_id = -1
);
void remove(
  const std::int64_t t_invoked,
  int id
);
}
