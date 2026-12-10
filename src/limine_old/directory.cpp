#include <cstdint>
#include <filesystem>
#include <format>
#include <fstream>
#include <string>

#include "config.h"
#include "fs/state.h"
#include "directory.h"

namespace Limine::Directory {
void add(
  const std::int64_t& t_invoked,
  const std::string& name,
  int parent_id
) {
  const std::filesystem::path limine_conf_filepath = Filesystem::get_limine_conf_filepath();
  const std::filesystem::path state_filepath{ Config::STATEFILE };

  Filesystem::get_lock(state_filepath);

  try {
    Filesystem::State::add(t_invoked, name, parent_id);
  }
  catch (const Filesystem::State::RaceError& e) {
    return;
  }

  Filesystem::get_lock(limine_conf_filepath);
  Filesystem::LimineConf::save();


  auto rlock = Filesystem::get_read_lock(state_filepath);
  std::ifstream rstate_file(state_filepath);

  std::string line;
  std::getline(rstate_file, line);

  Filesystem::validate_metadata(line);

  std::string new_state_pre = "";
  std::string new_state_post = "";
  const char delimiter = ' ';

  int max_node_id = -1;
  bool is_parent_section_reached = false;
  while (std::getline(rstate_file, line)) {
    const auto node_id_end = line.find(delimiter);

    if (node_id_end == std::string::npos)
      throw Limine::MalformedStateError(std::format("One or more fields is missing: {}", line));

    const auto parent_node_id_end = line.find(delimiter, node_id_end + 1);

    if (parent_node_id_end == std::string::npos)
      throw Limine::MalformedStateError(std::format("One or more fields is missing: {}", line));

    const int node_id = std::stoi(line.substr(0, node_id_end));
    const int parent_node_id = std::stoi(line.substr(node_id_end + 1, parent_node_id_end - node_id_end - 1));

    max_node_id = (node_id > max_node_id ? node_id : max_node_id);

    if (parent_node_id != parent_id) {
      if (!is_parent_section_reached) new_state_pre += '\n' + line;
      else new_state_post += '\n' + line;
      continue;
    }

    is_parent_section_reached = true;

    const auto name_start = line.find('"');
    const auto name_end = line.rfind('"')

    if (name_start == std::string::npos || name_end == std::string::npos)
      throw Limine::MalformedStateError(std::format("One or more fields is missing: {}", line));

    const std::string node_name = line.substr(name_start + 1, name_end - name_start - 1);

    if (node_name == name)
      throw Limine::NodeAlreadyExists(std::format("Directory with the same name already exists under parent id '{}': {}", parent_id, name));

    new_state_pre += '\n' + line;
  }

  if (!is_parent_section_reached)
    throw Limine::NodeNotFound(std::format("Could not find parent id: {}", parent_id));

  rstate_file.close();
  Filesystem::release_lock(rlock);

  auto wlock = Filesystem::get_write_lock(state_filepath);
  auto wlock_limine = Filesystem::get_write_lock(limine_conf_filepath);
  std::ofstream wstate_file(state_filepath);

  const std::string new_state = std::format(
    "{} {} {} {} {}",
    max_node_id + 1,
    parent_id,
    static_cast<char>(Limine::NodeType::DIRECTORY),
    name,
    t_invoked
  );

  // State file metadata
  wstate_file << std::format("# {} {}", Config::STATEFILE_ID, Config::STATEFILE_VER);
  wstate_file << new_state_pre;
  wstate_file << '\n' + new_state;
  wstate_file << new_state_post;

  wstate_file.close();
  Filesystem::release_lock(wlock);


}

void list(
  const std::int64_t t_invoked,
  int id
) {
  const std::filesystem::path state_filepath{ Config::STATEFILE };

  auto rlock = Filesystem::get_read_lock(state_filepath);
  std::ifstream rstate_file(state_filepath);

  std::string line;
  std::getline(rstate_file, line);

  Filesystem::validate_metadata(line);

  const char delimiter = ' ';

  bool is_node_found = false;
  const std::string new_state = "";
  while (getline(rstate_file, line)) {
    const auto node_id_end = line.find(delimiter);

    if (node_id_end == std::string::npos)
      throw Limine::MalformedStateError(std::format("One or more fields is missing: {}", line));

    const auto parent_node_id_end = line.find(delimiter, node_id_end + 1);

    if (parent_node_id_end == std::string::npos)
      throw Limine::MalformedStateError(std::format("One or more fields is missing: {}", line));

    const int node_id = std::stoi(line.substr(0, node_id_end));
    const int parent_node_id = std::stoi(line.substr(node_id_end + 1, parent_node_id_end - node_id_end - 1));

    if (parent_node_id == -1) {
      const auto name_start = line.find('"');
      const auto name_end = line.rfind('"')

      if (name_start == std::string::npos || name_end == std::string::npos)
        throw Limine::MalformedStateError(std::format("One or more fields is missing: {}", line));

      const std::string node_name = line.substr(name_start + 1, name_end - name_start - 1);

      if (node_name == old_name){
        is_node_found = true;

        new_state += '\n' + line.substr(0, name_start) + '"' + new_name + line.substr(name_end);

        continue;
      }
    }

    new_state += '\n' + line;
  }

  if (!is_node_found)
    throw Limine::NodeNotFound(std::format("Could not find node id: {}", id));

  rstate_file.close();
  Filesystem::release_lock(rlock);
}
void list(
  const std::int64_t t_invoked,
  const std::string& name, // assumes parent_id = -1
);

void rename(
  const std::int64_t t_invoked,
  const std::string& old_name, // assumes parent_id = -1
  const std::string& new_name
) {
  const std::filesystem::path state_filepath{ Config::STATEFILE };

  auto rlock = Filesystem::get_read_lock(state_filepath);
  std::ifstream rstate_file(state_filepath);

  std::string line;
  std::getline(rstate_file, line);

  Filesystem::validate_metadata(line);

  const char delimiter = ' ';

  bool is_node_found = false;
  const std::string new_state = "";
  while (getline(rstate_file, line)) {
    const auto node_id_end = line.find(delimiter);

    if (node_id_end == std::string::npos)
      throw Limine::MalformedStateError(std::format("One or more fields is missing: {}", line));

    const auto parent_node_id_end = line.find(delimiter, node_id_end + 1);

    if (parent_node_id_end == std::string::npos)
      throw Limine::MalformedStateError(std::format("One or more fields is missing: {}", line));

    const int node_id = std::stoi(line.substr(0, node_id_end));
    const int parent_node_id = std::stoi(line.substr(node_id_end + 1, parent_node_id_end - node_id_end - 1));

    if (parent_node_id == -1) {
      const auto name_start = line.find('"');
      const auto name_end = line.rfind('"')

      if (name_start == std::string::npos || name_end == std::string::npos)
        throw Limine::MalformedStateError(std::format("One or more fields is missing: {}", line));

      const std::string node_name = line.substr(name_start + 1, name_end - name_start - 1);

      if (node_name == old_name){
        is_node_found = true;

        new_state += '\n' + line.substr(0, name_start) + '"' + new_name + line.substr(name_end);

        continue;
      }
    }

    new_state += '\n' + line;
  }

  if (!is_node_found)
    throw Limine::NodeNotFound(std::format("Could not find node id: {}", id));

  rstate_file.close();
  Filesystem::release_lock(rlock);

  auto wlock = Filesystem::get_write_lock(state_filepath);
  std::ofstream wstate_file(state_filepath);

  // State file metadata
  wstate_file << std::format("# {} {}", Config::STATEFILE_ID, Config::STATEFILE_VER);
  wstate_file << new_state;

  wstate_file.close();
  Filesystem::release_lock(wlock);
}

void rename(
  const std::int64_t t_invoked,
  int id,
  const std::string& new_name
) {
  const std::filesystem::path state_filepath{ Config::STATEFILE };

  auto rlock = Filesystem::get_read_lock(state_filepath);
  std::ifstream rstate_file(state_filepath);

  std::string line;
  std::getline(rstate_file, line);

  Filesystem::validate_metadata(line);

  const char delimiter = ' ';

  bool is_node_found = false;
  const std::string new_state = "";
  while (getline(rstate_file, line)) {
    const auto node_id_end = line.find(delimiter);

    if (node_id_end == std::string::npos)
      throw Limine::MalformedStateError(std::format("One or more fields is missing: {}", line)); 

    const int node_id = std::stoi(line.substr(0, node_id_end));

    if (node_id == id) {
      is_node_found = true;

      const auto name_start = line.find('"');
      const auto name_end = line.rfind('"')

      if (name_start == std::string::npos || name_end == std::string::npos)
        throw Limine::MalformedStateError(std::format("One or more fields is missing: {}", line));

      new_state += '\n' + line.substr(0, name_start) + '"' + new_name + line.substr(name_end);

      continue;
    }

    new_state += '\n' + line;
  }

  if (!is_node_found)
    throw Limine::NodeNotFound(std::format("Could not find node id: {}", id));

  rstate_file.close();
  Filesystem::release_lock(rlock);

  auto wlock = Filesystem::get_write_lock(state_filepath);
  std::ofstream wstate_file(state_filepath);

  // State file metadata
  wstate_file << std::format("# {} {}", Config::STATEFILE_ID, Config::STATEFILE_VER);
  wstate_file << new_state;

  wstate_file.close();
  Filesystem::release_lock(wlock);
}

void remove(
  const std::int64_t t_invoked,
  const std::string& name, // assumes parent_id = -1
);
void remove(
  const std::int64_t t_invoked,
  int id
);
}
