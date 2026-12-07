cmake_minimum_required(VERSION 3.16)
project(genlimineconf LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_EXTENSIONS OFF)

add_executable(genlimineconf
    src/main.cpp
    src/cli/cli.cpp
    src/fs/option.cpp
    src/limine/update.cpp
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
