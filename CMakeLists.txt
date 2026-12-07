cmake_minimum_required(VERSION 3.16)
project(genlimineconf LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_EXTENSIONS OFF)

add_executable(genlimineconf
    src/main.cpp
    src/cli/cli.cpp
    src/limine/update.cpp
)

target_include_directories(genlimineconf
    PRIVATE
        ${CMAKE_CURRENT_SOURCE_DIR}/src
    SYSTEM PRIVATE
        ${CMAKE_CURRENT_SOURCE_DIR}/include
)

