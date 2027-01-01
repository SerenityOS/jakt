include(FetchContent)

FetchContent_Declare(Serenity
    GIT_REPOSITORY https://github.com/serenityos/serenity.git
    GIT_TAG origin/master
    GIT_SHALLOW TRUE
    SOURCE_DIR serenity
    EXCLUDE_FROM_ALL
)

if (SERENITY_SOURCE_DIR)
    set(FETCHCONTENT_SOURCE_DIR_SERENITY
        ${SERENITY_SOURCE_DIR}
        CACHE PATH
        "Developer's preexisting SerenityOS source directory" FORCE
    )
    message(STATUS
        "Using preexisting AK directory from SERENITY_SOURCE_DIR: ${SERENITY_SOURCE_DIR}/AK"
    )
endif()

FetchContent_GetProperties(Serenity)
if (NOT serenity_POPULATED)
    FetchContent_Populate(Serenity)
endif()

set(JAKT_AK_SOURCE_DIR "${serenity_SOURCE_DIR}/AK")
configure_file("${JAKT_AK_SOURCE_DIR}/Debug.h.in" "${CMAKE_CURRENT_BINARY_DIR}/generated/AK/Debug.h")
set(runtime_include_dirs "${CMAKE_CURRENT_BINARY_DIR}/generated" "${serenity_SOURCE_DIR}" "${JAKT_RUNTIME_DIRECTORY}")

if (NOT CMAKE_SKIP_INSTALL_RULES)
  install(DIRECTORY "${JAKT_AK_SOURCE_DIR}/"
    DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}/runtime/AK"
    COMPONENT Jakt_Development
    FILES_MATCHING PATTERN "*.h" PATTERN "*.cpp" PATTERN "Debug.h" EXCLUDE)
  install(FILES "${CMAKE_CURRENT_BINARY_DIR}/generated/AK/Debug.h"
    DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}/runtime/AK"
    COMPONENT Jakt_Development)
endif()

include("${CMAKE_CURRENT_LIST_DIR}/../cmake/jakt-runtime.cmake")
