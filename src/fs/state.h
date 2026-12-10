#pragma once

#include <cstdint>
#include <string>

namespace Filesystem::State {
void add(
  const std::int64_t& t_invoked,
  const std::string& name,
  int parent_id
);
}
