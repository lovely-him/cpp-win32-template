add_library(mylib SHARED mylib.cpp)
target_compile_definitions(mylib PRIVATE MYLIB_EXPORTS)
target_include_directories(mylib PUBLIC include)

install(TARGETS mylib RUNTIME DESTINATION .)
