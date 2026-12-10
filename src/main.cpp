#include <iostream>

#include "cli/cli.h"
//#include "fs/option.h"

int main(int argc, char* argv[]) {
  //auto options = Filesystem::GlobalOption::load();
  //std::cout << options << std::endl;

  return Cli::parse_args(argc, argv);
}
