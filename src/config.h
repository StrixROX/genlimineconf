#pragma once

#include <string_view>

namespace Config {
#ifdef APP_RELEASE_BUILD
inline constexpr std::string_view CONFDIR = "/etc/genlimineconf/global.conf.d";
inline constexpr std::string_view STATEFILE = "/var/lib/genlimineconf/state";
inline constexpr std::string_view CONTENTDIR = "/var/lib/genlimineconf/data";
#else
inline constexpr std::string_view CONFDIR = "dist/etc/genlimineconf/global.conf.d";
inline constexpr std::string_view STATEFILE = "dist/var/lib/genlimineconf/state";
inline constexpr std::string_view CONTENTDIR = "dist/var/lib/genlimineconf/data";
#endif

inline constexpr std::string_view CONFFILE_EXT = ".conf";
inline constexpr std::string_view STATEFILE_ID = "CONNECTION_TREE";
inline constexpr std::string_view STATEFILE_VER = "v1.0";
inline constexpr std::string_view CONTENTFILE_ID = "ENTRY";
inline constexpr std::string_view CONTENTFILE_VER = "v1.0";
inline constexpr std::string_view LOCKFILE_EXT = ".lock";
}
