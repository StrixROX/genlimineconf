cmake_minimum_required(VERSION 3.16)
project(genlimineconf LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_EXTENSIONS OFF)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

add_executable(genlimineconf
    src/main.cpp
    src/cli/cli.cpp
    src/cli/app.cpp
)

target_include_directories(genlimineconf
    PRIVATE
        ${CMAKE_CURRENT_SOURCE_DIR}/src
    SYSTEM PRIVATE
        ${CMAKE_CURRENT_SOURCE_DIR}/include
)

target_compile_definitions(genlimineconf PRIVATE
    $<$<CONFIG:Release>:APP_RELEASE_BUILD>
)

include(CheckIPOSupported)
check_ipo_supported(RESULT ipo_supported OUTPUT ipo_error)
if(ipo_supported)
  set_property(TARGET genlimineconf PROPERTY INTERPROCEDURAL_OPTIMIZATION_RELEASE TRUE)
endif()

if(CMAKE_CXX_COMPILER_ID MATCHES "GNU|Clang")
  target_compile_options(genlimineconf PRIVATE
    $<$<CONFIG:Release>:-Os>
    $<$<CONFIG:Release>:-ffunction-sections>
    $<$<CONFIG:Release>:-fdata-sections>
  )
  target_link_options(genlimineconf PRIVATE
    $<$<CONFIG:Release>:-Wl,--gc-sections>
  )
endif()
