cmake_minimum_required(VERSION 3.16)

project(danmark_personnummer
  VERSION 0.1.0
  DESCRIPTION "Validate the Personal Identification Number (CPR) of Denmark"
  HOMEPAGE_URL "https://github.com/publicprojects-io/danmark-personnummer/tree/main/implementations/cpp"
  LANGUAGES CXX)

include(GNUInstallDirs)

# The header-only library: link publicprojects::danmark_personnummer to get the include path and C++17.
add_library(danmark_personnummer INTERFACE)
add_library(publicprojects::danmark_personnummer ALIAS danmark_personnummer)
target_include_directories(danmark_personnummer INTERFACE
  $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/include>
  $<INSTALL_INTERFACE:${CMAKE_INSTALL_INCLUDEDIR}>)
target_compile_features(danmark_personnummer INTERFACE cxx_std_17)

# cmake --install puts the header and a package configuration in place, so that
# find_package(danmark_personnummer CONFIG REQUIRED) provides publicprojects::danmark_personnummer.
install(TARGETS danmark_personnummer EXPORT danmark_personnummer-targets)
install(DIRECTORY include/ DESTINATION ${CMAKE_INSTALL_INCLUDEDIR})
install(EXPORT danmark_personnummer-targets
  FILE danmark_personnummerConfig.cmake
  NAMESPACE publicprojects::
  DESTINATION ${CMAKE_INSTALL_LIBDIR}/cmake/danmark_personnummer)

# The tests build only when this is the top-level project, not when it is fetched by another.
if(CMAKE_SOURCE_DIR STREQUAL CMAKE_CURRENT_SOURCE_DIR)
  option(BUILD_TESTING "Build the tests" ON)
  if(BUILD_TESTING)
    enable_testing()
    add_executable(test_danmark_personnummer tests/test_danmark_personnummer.cpp tests/second_unit.cpp)
    target_link_libraries(test_danmark_personnummer PRIVATE publicprojects::danmark_personnummer)
    set_target_properties(test_danmark_personnummer PROPERTIES CXX_EXTENSIONS OFF)
    if(MSVC)
      target_compile_options(test_danmark_personnummer PRIVATE /W4 /WX /utf-8)
    else()
      target_compile_options(test_danmark_personnummer PRIVATE -Wall -Wextra -Wpedantic -Werror -Wconversion -Wsign-conversion -Wshadow)
    endif()
    add_test(NAME test_danmark_personnummer COMMAND test_danmark_personnummer)
  endif()
endif()
