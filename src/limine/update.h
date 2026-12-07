#pragma once

namespace Limine {
struct UpdateOpts {
  bool dry_run = false;
};

void update(UpdateOpts& opts);
}
