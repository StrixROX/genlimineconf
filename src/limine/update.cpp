#include <iostream>

#include "update.h"

namespace Limine {

void update(UpdateOpts& opts) {
  const bool dry_run = opts.dry_run;

  if (dry_run) {
    std::cout << "Writing config to stdout..." << std::endl;
  }
  else {
    std::cout << "Writing config to limine.conf..." << std::endl;
  }
}

}
