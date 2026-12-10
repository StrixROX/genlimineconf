#include <cstdint>
#include <string>

#include "entry.h"

namespace Limine::Entry {
void add(
  const std::int64_t& t_invoked,
  const std::string& name,
  int parent_id = -1
);

void show(
  const std::int64_t t_invoked,
  int id
);
void show(
  const std::int64_t t_invoked,
  const std::string& name, // assumes parent_id = -1
);

void rename(
  const std::int64_t t_invoked,
  const std::string& old_name, // assumes parent_id = -1
  const std::string& new_name
);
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
