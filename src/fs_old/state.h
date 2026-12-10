#pragma once

#include <stdexcept>
#include <unordered_map>
#include <ctime>

namespace Filesystem::State {
enum struct NodeType {
  ENTRY = 'f',
  DIRECTORY = 'd',
};

struct Node {
  int id;
  int parent_id;
  NodeType type;
  std::string name;
  time_t t_updated;
}

void load(std::unordered_map<int, std::vector<Node>>& children, std::unordered_map<int, std::string>& content);
void load(const int& id, std::unordered_map<int, std::vector<Node>>& children, std::unordered_map<int, std::string>& content);
void load(const std::string& name, std::unordered_map<int, std::vector<Node>>& children, std::unordered_map<int, std::string>& content);

bool purge();
bool replace(const std::unordered_map<int, std::vector<Node>>& children, const std::unordered_map<int, std::string>& content, const time_t& t_invoked);
bool update_node(const Node& node, const std::string& content, const time_t& t_invoked);
bool remove_node(const Node& node, const time_t& t_invoked);

// Errors
class StateFileError: public std::runtime_error {
public:
  explicit StateFileError(const std::string& message)
    : std::runtime_error(message) {}
}

class ContentFileError: public std::runtime_error {
public:
  explicit ContentFileError(const std::string& message)
    : std::runtime_error(message) {}
}
}
