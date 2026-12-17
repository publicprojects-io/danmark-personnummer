# An alternative to the Makefile:
#   cmake -S . -B build/cmake && cmake --build build/cmake && ctest --test-dir build/cmake
cmake_minimum_required(VERSION 3.16)
project(danmark_personnummer LANGUAGES C)

set(CMAKE_C_STANDARD 11)
set(CMAKE_C_STANDARD_REQUIRED ON)
set(CMAKE_C_EXTENSIONS OFF)

add_library(danmark_personnummer STATIC src/danmark_personnummer.c)
target_include_directories(danmark_personnummer PUBLIC ${CMAKE_CURRENT_SOURCE_DIR}/include)
if(NOT MSVC)
  target_compile_options(danmark_personnummer PRIVATE -Wall -Wextra -Wpedantic -Werror -Wconversion -Wsign-conversion)
endif()

include(CTest)
if(BUILD_TESTING)
  add_executable(test_danmark_personnummer tests/test_danmark_personnummer.c)
  target_link_libraries(test_danmark_personnummer PRIVATE danmark_personnummer)
  if(NOT MSVC)
    target_compile_options(test_danmark_personnummer PRIVATE -Wall -Wextra -Wpedantic -Werror -Wconversion -Wsign-conversion)
  endif()
  add_test(NAME test_danmark_personnummer COMMAND test_danmark_personnummer)
endif()
