#pragma once

#include <cstdint>
#include <optional>
#include <string>

namespace App {

struct UpdateArgs {
  bool dry_run = false;
};

struct AddDirArgs {
  bool is_kernel_dir = false;
  std::optional<int> parent_id;
  std::optional<std::string> parent_name;
  std::string name;
};

struct RemoveDirArgs {
  std::optional<int> parent_id;
  std::optional<std::string> parent_name;
  bool is_id = false;
  std::string target;
};

struct ListDirArgs {
  std::optional<int> parent_id;
  std::optional<std::string> parent_name;
  bool is_id = false;
  std::string target;
};

struct RenameDirArgs {
  std::optional<int> parent_id;
  std::optional<std::string> parent_name;
  bool is_id = false;
  std::string target;
  std::string new_name;
};

struct AddEntryArgs {
  bool is_kernel_dir = false;
  std::optional<int> parent_id;
  std::optional<std::string> parent_name;
  std::optional<std::int64_t> t_updated;
  std::string name;
  std::string data;
};

struct RemoveEntryArgs {
  bool is_kernel_dir = false;
  std::optional<int> parent_id;
  std::optional<std::string> parent_name;
  std::optional<std::int64_t> t_updated;
  bool is_id = false;
  std::string target;
};

struct ShowEntryArgs {
  bool is_kernel_dir = false;
  std::optional<int> parent_id;
  std::optional<std::string> parent_name;
  bool is_id = false;
  std::string target;
};

struct RenameEntryArgs {
  bool is_kernel_dir = false;
  std::optional<int> parent_id;
  std::optional<std::string> parent_name;
  std::optional<std::int64_t> t_updated;
  bool is_id = false;
  std::string target;
  std::string new_name;
};

void update(const UpdateArgs& args);
void add_dir(const AddDirArgs& args);
void remove_dir(const RemoveDirArgs& args);
void list_dir(const ListDirArgs& args);
void rename_dir(const RenameDirArgs& args);
void add_entry(const AddEntryArgs& args);
void remove_entry(const RemoveEntryArgs& args);
void show_entry(const ShowEntryArgs& args);
void rename_entry(const RenameEntryArgs& args);
void show_options();

}  // namespace App
