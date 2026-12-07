#include <filesystem>
#include <fstream>
#include <vector>
#include <unordered_map>
#include <iostream>

#include "config.h"
#include "option.h"

namespace Filesystem::GlobalOption {
std::string load() {
  std::string global_options = "";

  const std::filesystem::path conf_dir{ Config::CONFDIR };

  if (!std::filesystem::exists(conf_dir))
    return global_options;

  std::vector<std::filesystem::path> conf_file_paths;

  // Get list of .conf files in CONFDIR
  for (auto const& dir_entry: std::filesystem::directory_iterator{conf_dir}) {
    if (
        dir_entry.is_regular_file()
        && dir_entry.path().extension().string() == Config::CONFFILE_EXT
    )
      conf_file_paths.push_back(dir_entry.path().string());
  }

  if (conf_file_paths.size() == 0)
    return global_options;

  // Merge options from .conf files
  std::unordered_map<std::string, std::string> options;

  const std::string delimiter = ":";

  for (auto path: conf_file_paths) {
    if (!std::filesystem::exists(path)) continue;

    std::ifstream file(path.c_str());

    std::string line;
    while (std::getline(file, line)) {
      auto pos = line.find(delimiter);

      if (pos == std::string::npos) continue;

      std::string key = line.substr(0, pos);
      std::string value = line.substr(pos + 1);

      options.insert({key, value});
    }
  }

  // Write merged options to global_options
  for (auto option: options)
    global_options += option.first + delimiter + option.second + "\n";

  return global_options;
}
}
