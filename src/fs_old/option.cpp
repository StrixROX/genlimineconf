#include <filesystem>
#include <fstream>
#include <vector>
#include <unordered_map>
#include <iostream>

#include "config.h"
#include "option.h"

namespace {
std::shared_ptr<const std::vector<std::filesystem::path>> get_conf_filepaths() {
  const std::filesystem::path conf_dir{ Config::CONFDIR };

  // If conf_dir does not exist, return nullptr
  if (!std::filesystem::exists(conf_dir))
    return nullptr;

  std::vector<std::filesystem::path> conf_filepaths;

  // Get list of .conf files in conf_dir
  for (auto const& dir_entry : std::filesystem::directory_iterator{conf_dir}) {
    if (
        dir_entry.is_regular_file()
        && dir_entry.path().extension() == Config::CONFFILE_EXT
    )
      conf_filepaths.push_back(std::filesystem::absolute(dir_entry.path()));
  }

  return std::make_shared<const std::vector<std::filesystem::path>>(std::move(conf_filepaths));
}
}

namespace Filesystem::GlobalOption {
std::string load() {
  const auto conf_filepaths = get_conf_filepaths();

  // If there are no .conf files, skip everything and return ""
  if (!conf_filepaths)
    return "";

  std::string global_options = "";

  // Merge options from all the .conf files, priority increases in lexical order
  std::unordered_map<std::string, std::string> merged_options;

  const char delimiter = ':';

  for (auto const& path: *conf_filepaths) {
    std::ifstream conf_file(path);
    std::string line = "";

    while (std::getline(conf_file, line)) {
      auto const pos = line.find(delimiter);

      // If malformed, skip
      if (pos == std::string::npos) continue;

      const std::string key = line.substr(0, pos);
      const std::string value = line.substr(pos + 1);

      merged_options.insert({key, value});
    }
  }

  // Write merged options to global_options
  for (auto const& option: merged_options)
    global_options += option.first + delimiter + option.second + "\n";

  return global_options;
}
}
