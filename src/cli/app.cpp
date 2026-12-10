#include "app.h"

#include <cstdint>
#include <iostream>
#include <optional>
#include <string>

namespace App {
namespace {

std::string fmt_opt_int(const std::optional<int>& v) {
  return v ? std::to_string(*v) : "<none>";
}

std::string fmt_opt_i64(const std::optional<std::int64_t>& v) {
  return v ? std::to_string(*v) : "<none>";
}

std::string fmt_opt_str(const std::optional<std::string>& v) {
  return v ? ("\"" + *v + "\"") : "<none>";
}

const char* fmt_bool(bool b) {
  return b ? "true" : "false";
}

}  // namespace

void update(const UpdateArgs& args) {
  std::cout << "[App::update]\n"
            << "  dry_run: " << fmt_bool(args.dry_run) << "\n";
}

void add_dir(const AddDirArgs& args) {
  std::cout << "[App::add_dir]\n"
            << "  is_kernel_dir: " << fmt_bool(args.is_kernel_dir) << "\n"
            << "  parent_id: " << fmt_opt_int(args.parent_id) << "\n"
            << "  parent_name: " << fmt_opt_str(args.parent_name) << "\n"
            << "  name: \"" << args.name << "\"\n";
}

void remove_dir(const RemoveDirArgs& args) {
  std::cout << "[App::remove_dir]\n"
            << "  parent_id: " << fmt_opt_int(args.parent_id) << "\n"
            << "  parent_name: " << fmt_opt_str(args.parent_name) << "\n"
            << "  is_id: " << fmt_bool(args.is_id) << "\n"
            << "  target: \"" << args.target << "\"\n";
}

void list_dir(const ListDirArgs& args) {
  std::cout << "[App::list_dir]\n"
            << "  parent_id: " << fmt_opt_int(args.parent_id) << "\n"
            << "  parent_name: " << fmt_opt_str(args.parent_name) << "\n"
            << "  is_id: " << fmt_bool(args.is_id) << "\n"
            << "  target: \"" << args.target << "\"\n";
}

void rename_dir(const RenameDirArgs& args) {
  std::cout << "[App::rename_dir]\n"
            << "  parent_id: " << fmt_opt_int(args.parent_id) << "\n"
            << "  parent_name: " << fmt_opt_str(args.parent_name) << "\n"
            << "  is_id: " << fmt_bool(args.is_id) << "\n"
            << "  target: \"" << args.target << "\"\n"
            << "  new_name: \"" << args.new_name << "\"\n";
}

void add_entry(const AddEntryArgs& args) {
  std::cout << "[App::add_entry]\n"
            << "  is_kernel_dir: " << fmt_bool(args.is_kernel_dir) << "\n"
            << "  parent_id: " << fmt_opt_int(args.parent_id) << "\n"
            << "  parent_name: " << fmt_opt_str(args.parent_name) << "\n"
            << "  t_updated: " << fmt_opt_i64(args.t_updated) << "\n"
            << "  name: \"" << args.name << "\"\n"
            << "  data:\n" << args.data << "\n";
}

void remove_entry(const RemoveEntryArgs& args) {
  std::cout << "[App::remove_entry]\n"
            << "  is_kernel_dir: " << fmt_bool(args.is_kernel_dir) << "\n"
            << "  parent_id: " << fmt_opt_int(args.parent_id) << "\n"
            << "  parent_name: " << fmt_opt_str(args.parent_name) << "\n"
            << "  t_updated: " << fmt_opt_i64(args.t_updated) << "\n"
            << "  is_id: " << fmt_bool(args.is_id) << "\n"
            << "  target: \"" << args.target << "\"\n";
}

void show_entry(const ShowEntryArgs& args) {
  std::cout << "[App::show_entry]\n"
            << "  is_kernel_dir: " << fmt_bool(args.is_kernel_dir) << "\n"
            << "  parent_id: " << fmt_opt_int(args.parent_id) << "\n"
            << "  parent_name: " << fmt_opt_str(args.parent_name) << "\n"
            << "  is_id: " << fmt_bool(args.is_id) << "\n"
            << "  target: \"" << args.target << "\"\n";
}

void rename_entry(const RenameEntryArgs& args) {
  std::cout << "[App::rename_entry]\n"
            << "  is_kernel_dir: " << fmt_bool(args.is_kernel_dir) << "\n"
            << "  parent_id: " << fmt_opt_int(args.parent_id) << "\n"
            << "  parent_name: " << fmt_opt_str(args.parent_name) << "\n"
            << "  t_updated: " << fmt_opt_i64(args.t_updated) << "\n"
            << "  is_id: " << fmt_bool(args.is_id) << "\n"
            << "  target: \"" << args.target << "\"\n"
            << "  new_name: \"" << args.new_name << "\"\n";
}

void show_options() {
  std::cout << "[App::show_options]\n";
}

}  // namespace App
