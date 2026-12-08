cmake_minimum_required(VERSION 3.25)

project(vs_studio LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

set(CMAKE_RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin")
set(CMAKE_ARCHIVE_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/lib")
set(CMAKE_LIBRARY_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/lib")

if(EXPECT_PTR_SIZE AND NOT "${CMAKE_SIZEOF_VOID_P}" STREQUAL "${EXPECT_PTR_SIZE}")
    message(FATAL_ERROR
        "目标架构与预期不符：指针 ${CMAKE_SIZEOF_VOID_P} 字节，预期 ${EXPECT_PTR_SIZE} 字节。\n"
        "检查预设名称与实际激活的编译环境是否一致。")
endif()

if(MSVC)
    add_compile_options(/W4 /permissive- /utf-8)
    set(CMAKE_MSVC_RUNTIME_LIBRARY "MultiThreaded$<$<CONFIG:Debug>:Debug>")
endif()

enable_testing()

add_subdirectory(src/mylib)
add_subdirectory(src)
add_subdirectory(tests)
