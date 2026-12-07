#pragma once

#include <string_view>

namespace Config {
#ifdef APP_RELEASE_BUILD
inline constexpr std::string_view CONFDIR = "/etc/genlimineconf/global.conf.d";
#else
inline constexpr std::string_view CONFDIR = "dist/etc/genlimineconf/global.conf.d";
#endif

inline constexpr std::string_view CONFFILE_EXT = ".conf";
}
