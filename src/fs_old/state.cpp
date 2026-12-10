#include <ctime>
#include <filesystem>
#include <fstream>
#include <vector>
#include <unordered_map>

#include "config.h"
#include "state.h"

namespace {
vector<std::string> split(const std::string& str, const char delimiter) {
  std::vector<std::string> parts;

  int start = 0;
  int end = 0;
  while (end < line.size() && end != std::string::npos) {
    end = line.find(delimiter, end + 1);
    parts.push_back(line.substr(start, end - start));

    start = end + 1;
  }

  return parts;
}

bool check_metadata(const std::string& metadata) {
  const char delimiter = ' ';

  std::vector<std::string> fields = split(metadata, delimiter);

  switch (fields[1]) {
    case Config::STATEFILE_ID:
      if (fields[2] < std::string(Config::STATEFILE_VER))
        throw StateFileError(std::format("Version too low: {}", metadata));
      break;
    case Config::CONTENTFILE_ID:
      if (fields[2] < std::string(Config::CONTENTFILE_VER))
        throw StateFileError(std::format("Version too low: {}", metadata));
      break;
    default:
      throw StateFileError(std::format("Invalid metadata header: {}", metadata));
  }

  return true;
}

void parse_node(NodeType& node, const std::string& state) {
  const char delimiter = ' ';
  const std::vector<std::string> fields = split(state, delimiter);

  if (fields.size() < 5)
    throw StateFileError(std::format("Field count mismatch: {}", line));

  if (
    fields[0].size() == 0         // node id
    || fields[1].size() == 0      // node parent id
    || fields[2].size() == 0      // node type ('d' or 'f')
    || fields[3].size() == 0      // node name (might have been split into subsequent parts)
    || fields.back().size() == 0  // node t_updated (last modified, in epoch time)
  )
    throw StateFileError(std::format("One or more empty fields: {}", line));

  const int id = std::stoi(fields[0]);
  const int parent_id = std::stoi(fields[1]);
  const NodeType type;

  // Evaluate node type
  if (fields.size() != 1)
      throw StateFileError(std::format("Invalid field type '{}': {}", fields[2], line));

  switch (fields[2][0]) {
    case static_cast<char>(NodeType::ENTRY):
      type = NodeType::ENTRY;
      break;
    case static_cast<char>(NodeType::DIRECTORY):
      type = NodeType::DIRECTORY;
      break;
    default:
      throw StateFileError(std::format("Invalid field type '{}': {}", fields[2][0], line));
  }

  // Evaluate name
  std::string name = fields[3];
  for (int i = 4; i < fields.size() - 1; i++) name += delimiter + fields[i];

  const std::time_t t_updated = static_cast<std::time_t>(std::stoll(fields.back()));

  // Assign derived values
  node.id = id;
  node.parent_id = parent_id;
  node.type = type;
  node.name = name;
  node.t_updated = t_updated;
}

void load_content(std::string& content, const std::filesystem::path& path) {
  std::ifstream content_file(path);
  std::string line = "";

  // Check metadata in first line
  std::getline(file, line);
  check_metadata(line);

  const char delimited = ':';
  while (std::getline(file, line)) {
    auto pos = line.find(delimiter);
    if (pos != std::string::npos)
      content += line;
  }
}

std::string get_state_by_id(const int& id, const std::ifstream& state_file, std::unordered_map<int, std::string>& line_map) {
  const char delimiter = ' ';
  std::string line = "";

  while (line_map.count(id) == 0 && std::getline(state_file, line)) {
    const auto node_id_end = line.find(delimiter);

    if (node_id_end == std::string::npos)
      continue;

    const int node_id = std::stoi(line.substr(0, node_id_end));

    line_map[node_id] = line;
  }

  if (line_map.count(id) == 0)
    throw StateFileError(std::format("Missing node id '{}' from state", id));

  return line_map[id];
}

// Get id from name, only for nodes with parent id -1
int get_id(const std::string& name, const std::ifstream& state_file, std::unordered_map<int, std::string>& line_map) {
  const char delimiter = ' ';
  std::string line = "";

  while (std::getline(state_file, line)) {
    const auto node_id_end = line.find(delimiter);
    if (node_id_end == std::string::npos)
      throw StateFileError(std::format("One or more empty fields: {}", line));

    const int node_id = std::stoi(line.substr(0, node_id_end));

    const auto parent_node_id_end = line.find(delimiter, node_id_end + 1);
    if (parent_node_id_end == std::string::npos)
      throw StateFileError(std::format("One or more empty fields: {}", line));

    const int parent_node_id = std::stoi(line.substr(node_id_end + 1, parent_node_id_end));

    line_map[node_id] = line;

    if (parent_node_id == -1 && line.find(name)) {
      return node_id;
    }
  }

  throw StateFileError(std::format("Missing node with name '{}' and parent '-1' from state", name));
}

void load_upto_root_by_id(
  const int& id,
  std::unordered_map<int, std::vector<Node>>& children,
  std::unordered_map<int, std::string>& content,
  std::unordered_map<int, std::string>& line_map,
) {
  const std::filesystem::path state_file{ Config::STATEFILE };
  const std::filesystem::path content_dir{ Config::CONTENTDIR };

  if (!std::filesystem::exists(state_file))
    return;

  std::ifstream file(state_file.c_str());

  {
    std::string line = "";

    // Check metadata in first line
    std::getline(file, line);
    check_metadata(line);
  }

  int current_node_id = id;
  while (current_node_id != -1) {
    std::string current_node_state = get_state_by_id(current_node_id, file, line_map);

    Node node;
    parse_node(node, current_node_state);

    children[node.parent_id].push_back(node);

    if (node.type == NodeType::DIRECTORY) {
      current_node_id = node.parent_id;
      continue;
    }

    const std::filesystem::path content_filepath = content_dir.append(std::to_string(node.id));

    if (!std::filesystem::exists(content_file))
      throw ContentFileError(std::format("Content file missing for node id '{}'", node.id));

    std::string entry_content = "";
    load_content(entry_content, content_filepath);

    content[node.id] = entry_content;
  }
}
}

namespace Filesystem::State {
void load(std::unordered_map<int, std::vector<Node>>& children, std::unordered_map<int, std::string>& content) {
  const std::filesystem::path state_file{ Config::STATEFILE };
  const std::filesystem::path content_dir{ Config::CONTENTDIR };

  if (!std::filesystem::exists(state_file))
    return;

  std::ifstream file(state_file.c_str());
  std::string line = "";

  // Check metadata in first line
  std::getline(file, line);
  check_metadata(line);

  while (std::getline(file, line)) {
    NodeType node;
    parse_node(node, line);

    children[node.parent_id].push_back(node);

    if (node.type == NodeType::DIRECTORY)
      continue;

    const std::filesystem::path content_filepath = content_dir.append(std::to_string(node.id));

    if (!std::filesystem::exists(content_file))
      throw ContentFileError(std::format("Content file missing for node id '{}'", node.id));

    std::string entry_content = "";
    load_content(entry_content, content_filepath);

    content[node.id] = entry_content;
  }
}

void load(const int& id, std::unordered_map<int, std::vector<Node>>& children, std::unordered_map<int, std::string>& content) {
  std::unordered_map<int, std::string> line_map;

  load_upto_root_by_id(id, children, content, line_map);
}

void load(const std::string& name, std::unordered_map<int, std::vector<Node>>& children, std::unordered_map<int, std::string>& content) {
  std::unordered_map<int, std::string> line_map;

  const int node_id = get_id(name, file, line_map);
  load_upto_root_by_id(node_id, children, content, line_map);
}

void purge() {
  const std::filesystem::path state_file{ Config::STATEFILE };
  const std::filesystem::path content_dir{ Config::CONTENTDIR };

  std::filesystem::remove(state_file);
  std::filesystem::remove_all(content_dir);
}

void replace(const std::unordered_map<int, std::vector<Node>>& children, const std::unordered_map<int, std::string>& content, const time_t& t_invoked) {
  purge();

  const std::filesystem::path content_dir{ Config::CONTENTDIR };

  std::filesystem::create_directory(content_dir);

  std::ofstream state_file(static_cast<std::filesystem::path>(Config::STATEFILE));

  // Write state file metadata
  state_file << std::format("# {} {} {}", Config::STATEFILE_ID, Config::STATEFILE_VER, t_invoked);

  for (auto entry: children) {
    for (auto node: entry.second) {
      // Write state file
      state_file << std::endl << std::format("{} {} {} {} {}", node.id, node.parent_id, static_cast<char>(node.type), node.name, node.t_updated);

      if (node.type != NodeType::ENTRY)
        continue;

      std::ofstream content_file(content_dir.append(std::to_string(node.id)));

      // Write content file metadata
      content_file << std::format("# {} {} {}", Config::CONTENTFILE_ID, Config::CONTENTFILE_VER, node.t_updated) << std::endl;
      // Write content
      content_file << content[node.id];
    }
  }
}

void update_node(const Node& node, const std::string& content, const time_t& t_invoked) {
  const std::filesystem::path state_file{ Config::STATEFILE };
  const std::filesystem::path content_dir{ Config::CONTENTDIR };

  std::ifstream rfile(state_file.c_str());

  std::string line = "";

  // Check metadata in first line
  std::getline(rfile, line);
  check_metadata(line);

  while (std::getline(rfile, line)) {
    
  }




  std::filesystem::create_directory(content_dir);

  std::ofstream state_file(static_cast<std::filesystem::path>(Config::STATEFILE));

  // Write state file metadata
  state_file << std::format("# {} {} {}", Config::STATEFILE_ID, Config::STATEFILE_VER, t_invoked);



  for (auto entry: children) {
    for (auto node: entry.second) {
      // Write state file
      state_file << std::endl << std::format("{} {} {} {} {}", node.id, node.parent_id, static_cast<char>(node.type), node.name, node.t_updated);

      if (node.type != NodeType::ENTRY)
        continue;

      std::ofstream content_file(content_dir.append(std::to_string(node.id)));

      // Write content file metadata
      content_file << std::format("# {} {} {}", Config::CONTENTFILE_ID, Config::CONTENTFILE_VER, node.t_updated) << std::endl;
      // Write content
      content_file << content[node.id];
    }
  }
}

void remove_node(const Node& node);
}
