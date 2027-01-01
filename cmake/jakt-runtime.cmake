# The root CMakeLists.txt uses add_subdirectory() to choose runtime/ (live)
# or bootstrap/ (bundled snapshot). That directory's CMakeLists.txt sets:
#   JAKT_RUNTIME_DIRECTORY: Jakt runtime sources, including Main.cpp
#   JAKT_AK_SOURCE_DIR:    AK sources and their CMakeLists.txt
#   runtime_include_dirs:  C++ include roots, in search order
# It then uses include() to run this file in the same directory scope.
# Including this file defines the two archives that add_jakt_executable()
# links: jakt_main_<triple> for the C++ entry point and
# jakt_runtime_<triple> for AK and the Jakt support code.

# Needed by AK's CMakeLists.
function(serenity_install_headers name)
endfunction()
function(serenity_install_sources name)
endfunction()

add_subdirectory("${JAKT_AK_SOURCE_DIR}" "${CMAKE_CURRENT_BINARY_DIR}/ak")

list(FILTER AK_SOURCES EXCLUDE REGEX ".*Time.cpp") # None of these build on windows, but they're not necessary for the runtime anyway.
set(RUNTIME_SOURCES
    ${AK_SOURCES}
    "${JAKT_RUNTIME_DIRECTORY}/IO/File.cpp"
    "${JAKT_RUNTIME_DIRECTORY}/Jakt/PrettyPrint.cpp"
    "${JAKT_RUNTIME_DIRECTORY}/Jakt/ByteStringBuilder.cpp"
)

# FIXME: create a new external_project foreach(target IN LISTS JAKT_RUNTIME_TARGETS)
function(make_jakt_runtime_available JAKT_RUNTIME_TARGET)
  if (NOT DEFINED JAKT_RUNTIME_TARGET)
    message(FATAL_ERROR "make_jakt_runtime_available called without a required target argument")
  endif()

  cmake_parse_arguments(PARSE_ARGV 1 JAKT_RUNTIME "" "" "VAR_NAME")
  message(STATUS "Making the jakt runtime available for ${JAKT_RUNTIME_TARGET}")
  set(library_name jakt_runtime_${JAKT_RUNTIME_TARGET})
  add_library(${library_name} STATIC ${RUNTIME_SOURCES})

  if (CMAKE_CXX_COMPILER_ID STREQUAL "Clang" AND WIN32)
      # Need to also link in libclang_rt.
      execute_process(
        COMMAND ${CMAKE_CXX_COMPILER} -target ${JAKT_RUNTIME_TARGET} -print-resource-dir
        OUTPUT_VARIABLE CLANG_RESOURCE_DIR
        OUTPUT_STRIP_TRAILING_WHITESPACE
      )
      string(REGEX MATCH "^[^-]*" arch ${JAKT_RUNTIME_TARGET})
      if (arch STREQUAL "amd64")
        set(arch "x86_64")
      elseif (arch STREQUAL "x86")
        set(arch "i686")
      elseif (arch STREQUAL "arm64")
        set(arch "aarch64")
      endif()
      set(libclang_rt_path "${CLANG_RESOURCE_DIR}/lib/windows/clang_rt.builtins-${arch}.lib")
      message(STATUS "Linking in libclang_rt: ${libclang_rt_path}")
      target_link_libraries(${library_name} PUBLIC "${libclang_rt_path}")

      set("LIBCLANG_RT_PATH_${JAKT_RUNTIME_TARGET}" ${libclang_rt_path} CACHE FILEPATH "Path to libclang_rt for ${JAKT_RUNTIME_TARGET}" FORCE)
  endif()

  target_link_libraries(${library_name} PRIVATE Threads::Threads)

  set(main_name jakt_main_${JAKT_RUNTIME_TARGET})
  add_library(${main_name} STATIC "${JAKT_RUNTIME_DIRECTORY}/Main.cpp")

  foreach(target IN ITEMS ${library_name} ${main_name})
    add_jakt_compiler_flags(${target})
    target_include_directories(${target} PUBLIC
      "$<BUILD_INTERFACE:${runtime_include_dirs}>"
      "$<INSTALL_INTERFACE:${CMAKE_INSTALL_INCLUDEDIR}/runtime>"
    )
    apply_output_rules(${target} TARGET_DIR ${JAKT_RUNTIME_TARGET})
  endforeach()

  set_target_properties(${runtime_name} ${main_name} PROPERTIES POSITION_INDEPENDENT_CODE ON)

  add_library(Jakt::jakt_runtime_${JAKT_RUNTIME_TARGET} ALIAS jakt_runtime_${JAKT_RUNTIME_TARGET})
  add_library(Jakt::jakt_main_${JAKT_RUNTIME_TARGET} ALIAS jakt_main_${JAKT_RUNTIME_TARGET})

  if (JAKT_RUNTIME_VAR_NAME)
    set(${JAKT_RUNTIME_VAR_NAME}
        ${library_name}
        ${main_name}
        PARENT_SCOPE)
  endif()
endfunction(make_jakt_runtime_available)

make_jakt_runtime_available("${JAKT_TARGET_TRIPLE}")

add_library(Jakt::jakt_runtime ALIAS jakt_runtime_${JAKT_TARGET_TRIPLE})
add_library(Jakt::jakt_main ALIAS jakt_main_${JAKT_TARGET_TRIPLE})
